module DocuWare
  class Client
    class AuthenticationError < StandardError; end
    class RequestError < StandardError; end

    CACHE_KEY = 'docuware_access_token'

    attr_reader :access_token

    def initialize(config = nil)
      @config = config || DocuWare.configuration
      @access_token = cache.read(CACHE_KEY)
    end

    # Authenticates with DocuWare using OAuth2 password grant (Identity Service)
    # @return [String] The access token
    def authenticate!
      identity_url = @config.identity_service_url || get_identity_service_url

      log(:info, "DocuWare: Authenticating with Identity Service: #{identity_url}")

      response = Faraday.post("#{identity_url}/connect/token") do |req|
        req.headers['Content-Type'] = 'application/x-www-form-urlencoded'
        req.headers['Accept'] = 'application/json'
        req.body = URI.encode_www_form(
          grant_type: 'password',
          username: @config.username,
          password: @config.password,
          scope: 'docuware.platform',
          client_id: @config.client_id
        )
      end

      unless response.success?
        error_body = JSON.parse(response.body) rescue response.body
        log(:error, "DocuWare Authentication Failed: #{response.status} - #{error_body}")
        raise AuthenticationError, "Authentication failed: #{error_body['error_description'] || error_body}"
      end

      data = JSON.parse(response.body)
      @access_token = data['access_token']

      cache.write(CACHE_KEY, @access_token, expires_in: @config.token_expiry)

      log(:info, "DocuWare: Successfully authenticated. Token cached for #{@config.token_expiry}s")

      @access_token
    rescue Faraday::Error => e
      raise AuthenticationError, "Failed to authenticate: #{e.message}"
    end

    # Gets the Identity Service URL from DocuWare Platform
    # @return [String] The Identity Service URL
    def get_identity_service_url
      response = Faraday.get("#{@config.base_url}/DocuWare/Platform/Home/IdentityServiceInfo") do |req|
        req.headers['Accept'] = 'application/json'
      end
      data = JSON.parse(response.body)
      data['IdentityServiceUrl']
    rescue => e
      raise AuthenticationError, "Failed to get Identity Service URL: #{e.message}"
    end

    # Lists all file cabinets
    # @return [Array<Hash>] Array of file cabinet objects
    def file_cabinets
      ensure_authenticated!

      response = get_with_redirects('/DocuWare/Platform/FileCabinets')
      handle_response(response)

      data = JSON.parse(response.body)
      (data['FileCabinet'] || []).reject { |fc| fc['IsBasket'] }
    rescue Faraday::Error => e
      raise RequestError, "Failed to fetch file cabinets: #{e.message}"
    end

    # Lists documents in a file cabinet
    # @param cabinet_id [String] The file cabinet ID
    # @param params [Hash] Query parameters (page, per_page, search, etc.)
    # @return [Hash] Response with documents and pagination info
    def documents(cabinet_id, params = {})
      ensure_authenticated!

      query_params = build_query_params(params)

      response = get_with_redirects("/DocuWare/Platform/FileCabinets/#{cabinet_id}/Documents", query_params)
      handle_response(response)

      JSON.parse(response.body)
    rescue Faraday::Error => e
      raise RequestError, "Failed to fetch documents: #{e.message}"
    end

    # Gets search dialogs for a file cabinet
    # @param cabinet_id [String] The file cabinet ID
    # @return [Array<Hash>] Array of dialog objects
    def dialogs(cabinet_id)
      ensure_authenticated!

      response = get_with_redirects("/DocuWare/Platform/FileCabinets/#{cabinet_id}/Dialogs")
      handle_response(response)

      data = JSON.parse(response.body)
      data['Dialog'] || []
    rescue Faraday::Error => e
      raise RequestError, "Failed to fetch dialogs: #{e.message}"
    end

    # Searches documents by index fields using a DialogExpression
    # @param cabinet_id [String] The file cabinet ID
    # @param conditions [Hash] Field conditions, e.g. { 'TYPE_DE_DOCUMENT' => 'Facture FVE' }
    # @param dialog_id [String] Optional search dialog ID (auto-detected if omitted)
    # @param page [Integer] 0-based page number
    # @param per_page [Integer] Number of results per page
    # @return [Hash] Response with matching documents
    def search_documents(cabinet_id, conditions, dialog_id: nil, page: nil, per_page: nil)
      ensure_authenticated!

      dialog_id ||= default_search_dialog_id(cabinet_id)

      expression = {
        'Condition' => conditions.map { |field, value|
          { 'DBName' => field, 'Value' => Array(value) }
        },
        'Operation' => 'And',
        'SortOrder' => [
          { 'Field' => 'DATE', 'Direction' => 'Desc' },
          { 'Field' => 'NDEG_DOCUMENT', 'Direction' => 'Asc' }
        ]
      }

      response = connection.post(
        "/DocuWare/Platform/FileCabinets/#{cabinet_id}/Query/DialogExpression",
        expression.to_json
      ) do |req|
        req.params['dialogId'] = dialog_id
        req.params['count'] = per_page if per_page
        req.params['start'] = page.to_i * per_page.to_i if page && per_page
        req.headers['Content-Type'] = 'application/json'
      end
      handle_response(response)

      JSON.parse(response.body)
    rescue Faraday::Error => e
      raise RequestError, "Failed to search documents: #{e.message}"
    end

    # Downloads a document
    # @param cabinet_id [String] The file cabinet ID
    # @param document_id [String] The document ID
    # @return [String] The document content as binary string
    def download_document(cabinet_id, document_id)
      ensure_authenticated!

      response = connection.get("/DocuWare/Platform/FileCabinets/#{cabinet_id}/Documents/#{document_id}/FileDownload")
      handle_response(response)

      response.body
    rescue Faraday::Error => e
      raise RequestError, "Failed to download document: #{e.message}"
    end

    # Gets document details including fields
    # @param cabinet_id [String] The file cabinet ID
    # @param document_id [String] The document ID
    # @return [Hash] Document details
    def document_details(cabinet_id, document_id)
      ensure_authenticated!

      response = connection.get("/DocuWare/Platform/FileCabinets/#{cabinet_id}/Documents/#{document_id}")
      handle_response(response)

      JSON.parse(response.body)
    rescue Faraday::Error => e
      raise RequestError, "Failed to fetch document details: #{e.message}"
    end

    private

    def cache
      @config.cache || NullCache.new
    end

    def log(level, message)
      @config.logger&.send(level, message)
    end

    def connection(authenticated: true)
      Faraday.new(url: @config.base_url) do |f|
        f.request :multipart
        f.request :url_encoded
        f.adapter Faraday.default_adapter

        if authenticated && @access_token
          f.headers['Authorization'] = "Bearer #{@access_token}"
        end

        f.headers['Accept'] = 'application/json'
      end
    end

    def get_with_redirects(url, params = {}, max_redirects = 5)
      redirects = 0
      current_url = url

      loop do
        log(:info, "DocuWare: GET #{current_url} (params: #{params.inspect})")
        response = connection.get(current_url, params)
        log(:info, "DocuWare: Response status: #{response.status}")

        return response if response.status == 200

        if [301, 302, 303, 307, 308].include?(response.status)
          raise RequestError, "Too many redirects" if redirects >= max_redirects

          location = response.headers['location']
          log(:info, "DocuWare: Redirect to: #{location}")
          raise RequestError, "Redirect without location header" unless location

          current_url = location.start_with?('http') ? location : "#{@config.base_url}#{location}"
          log(:info, "DocuWare: Following redirect to: #{current_url}")

          redirects += 1
          params = {}
          next
        end

        log(:error, "DocuWare: Unexpected status #{response.status}, body: #{response.body[0..200]}")
        return response
      end
    end

    def default_search_dialog_id(cabinet_id)
      dialog = dialogs(cabinet_id).find { |d| d['Type'] == 'Search' }
      raise RequestError, "No search dialog found for cabinet #{cabinet_id}" unless dialog
      dialog['Id']
    end

    def ensure_authenticated!
      @access_token ||= cache.read(CACHE_KEY)
      authenticate! if @access_token.nil?
    end

    def handle_response(response)
      unless response.success?
        error_message = extract_error_message(response)
        raise RequestError, "HTTP #{response.status}: #{error_message}"
      end
    end

    def extract_error_message(response)
      JSON.parse(response.body)['message'] rescue response.body
    end

    def build_query_params(params)
      query = {}

      query[:start] = params[:page].to_i * params[:per_page].to_i if params[:page]
      query[:count] = params[:per_page] if params[:per_page]

      if params[:search].present?
        query[:q] = params[:search]
      end

      if params[:fields].present?
        query[:fields] = params[:fields].join(',')
      end

      query
    end

    # Fallback cache used when no cache is configured
    class NullCache
      def read(_key) = nil
      def write(_key, _value, **_opts) = nil
    end
  end
end
