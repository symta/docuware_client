lib = File.expand_path('../lib', __FILE__)
$LOAD_PATH.unshift(lib) unless $LOAD_PATH.include?(lib)
require 'docu_ware/version'

Gem::Specification.new do |spec|
  spec.name          = "docu_ware"
  spec.version       = DocuWare::VERSION
  spec.authors       = ["Michael Brung"]
  spec.email         = ["mbrung@gmail.com"]

  spec.summary       = "Client DocuWare Platform API (OAuth2)"
  spec.homepage      = "https://github.com/symta"

  spec.files         = `git ls-files -z 2>/dev/null`.split("\x0").reject { |f| f.match(%r{^(test|spec|features)/}) }
  spec.require_paths = ["lib"]

  spec.metadata['allowed_push_host'] = "https://rubygems.org"

  spec.add_runtime_dependency "faraday"
  spec.add_runtime_dependency "faraday-httpclient"
  spec.add_runtime_dependency "faraday-multipart"
  spec.add_runtime_dependency "activemodel"

  spec.add_development_dependency "minitest", "~> 5.1"
  spec.add_development_dependency "rake"
  spec.add_development_dependency "webmock"
end
