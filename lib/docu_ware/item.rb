module DocuWare
  class Item
    include ActiveModel::Model

    def self.fields
      %w[
        TYPE_DE_DOCUMENT
        NDEG_DONNEUR_D_ORDRE
        NDEG_DOCUMENT
        DATE
        NDEG_COMMANDE
        NDEG_DEVIS
        MONTANT_HT
        TYPE_DE_RETOUR
        TYPE_DE_COMMANDE
        NDEG_DOC_EXTERNE
      ].freeze
    end

    attr_reader :id

    fields.each do |field_name|
      attr_accessor field_name.downcase
    end

    def initialize(data)
      @id = data["Id"]

      (data["Fields"] || []).each do |field|
        name = field["FieldName"]
        next unless self.class.fields.include?(name)
        self.send("#{name.downcase}=", field["Item"])
      end
    end

    def date=(value)
      if value =~ /\/Date\((\d+)\)\//
        @date = Time.at($1.to_i / 1000).to_date
      end
    end
  end
end
