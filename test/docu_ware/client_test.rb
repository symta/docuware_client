require_relative '../minitest_helper'

module DocuWare
  class ClientTest < Minitest::Test
    def setup
      DocuWare.configuration do |config|
        config.base_url = 'https://test.docuware.cloud'
        config.username = 'user'
        config.password = 'pass'
      end
      @client = DocuWare::Client.new
    end

    def test_initializes_with_nil_access_token
      assert_nil @client.access_token
    end

    def test_responds_to_authentication_methods
      assert_respond_to @client, :authenticate!
      assert_respond_to @client, :file_cabinets
      assert_respond_to @client, :documents
      assert_respond_to @client, :download_document
      assert_respond_to @client, :document_details
      assert_respond_to @client, :search_documents
    end

    def test_uses_configured_base_url
      assert_equal 'https://test.docuware.cloud', DocuWare.configuration.base_url
    end

    # Note: tests d'intégration HTTP à compléter avec WebMock
    # Exemple :
    # def test_authenticate_sets_access_token
    #   stub_request(:post, "https://test.docuware.cloud/connect/token")
    #     .to_return(status: 200, body: { access_token: "tok", expires_in: 3600 }.to_json)
    #   @client.authenticate!
    #   refute_nil @client.access_token
    # end
  end
end
