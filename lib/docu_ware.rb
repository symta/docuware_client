require "active_model"
require "faraday"
require "faraday/multipart"

require "docu_ware/version"
require "docu_ware/configuration"
require "docu_ware/item"
require "docu_ware/client"

module DocuWare
  mattr_accessor :configuration

  def self.configuration
    if block_given?
      yield(@@configuration ||= Configuration.new)
    else
      @@configuration
    end
  end
end
