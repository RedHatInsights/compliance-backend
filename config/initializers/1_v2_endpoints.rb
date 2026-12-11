# frozen_string_literal: true

required = %i[host_inventory]
required << :rbac unless ActiveModel::Type::Boolean.new.cast(Settings.disable_rbac)

required.each do |name|
  endpoint = Settings.v2_endpoints&.dig(name, :service)
  raise "Clowder V2 dependency endpoint #{name}/service is missing" unless endpoint

  ca_certificate = endpoint.ca_certificate
  if ca_certificate && !File.readable?(ca_certificate)
    raise "Clowder V2 ca_certificate for #{name}/service is not readable: #{ca_certificate}"
  end
end
