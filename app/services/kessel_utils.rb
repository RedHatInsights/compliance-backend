# frozen_string_literal: true

require 'kessel-sdk'

# Utilities used by Kessel
class KesselUtils
  WORKSPACE_CACHE_PREFIX = 'compliance/kessel/workspace_default'
  WORKSPACE_CACHE_EXPIRY = 1.day

  class << self
    include Kessel::RBAC::V2
    include Kessel::Auth

    def get_default_workspace_id(auth, identity_header)
      parsed_identity = Insights::Api::Common::IdentityHeader.new(identity_header)
      org_id = parsed_identity.org_id

      Rails.cache.fetch(workspace_cache_key(org_id), expires_in: WORKSPACE_CACHE_EXPIRY) do
        fetch_workspace_id(auth, org_id)
      end
    end

    private

    def workspace_cache_key(org_id)
      "#{WORKSPACE_CACHE_PREFIX}/#{org_id}"
    end

    def fetch_workspace_id(auth, org_id)
      rbac = Settings.v2_endpoints.rbac.service

      fetch_default_workspace(
        rbac.url,
        org_id,
        auth: oauth2_auth_request(auth),
        http_client: rbac_http_client(rbac)
      ).id
    end

    # The SDK would otherwise build a plain-HTTP client, so https and ca_certificate need to be applied here
    def rbac_http_client(endpoint)
      uri = URI.parse(endpoint.url)
      Net::HTTP.new(uri.host, uri.port).tap do |http|
        http.use_ssl = uri.scheme == 'https'
        http.ca_file = endpoint.ca_certificate if endpoint.ca_certificate
      end
    end
  end
end
