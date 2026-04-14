module DocuWare
  class Configuration
    attr_accessor :base_url, :identity_service_url,
                  :username, :password, :client_id,
                  :cache, :logger, :token_expiry

    def initialize
      @base_url      = 'https://your-organization.docuware.cloud'
      @client_id     = 'docuware.platform.net.client'
      @token_expiry  = 50 * 60  # secondes (les tokens expirent en 1h)
      @cache         = nil      # duck-type : répond à read/write
      @logger        = nil      # duck-type : répond à info/error
    end
  end
end
