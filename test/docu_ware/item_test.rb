require_relative '../minitest_helper'

module DocuWare
  class ItemTest < Minitest::Test
    def test_initializes_from_api_response
      data = {
        "Id" => 42,
        "Fields" => [
          { "FieldName" => "TYPE_DE_DOCUMENT", "Item" => "Facture FVE" },
          { "FieldName" => "NDEG_DOCUMENT", "Item" => "FA-2024-001" },
          { "FieldName" => "DATE", "Item" => "/Date(1704067200000)/" },
          { "FieldName" => "MONTANT_HT", "Item" => "1500.00" }
        ]
      }

      item = Item.new(data)

      assert_equal 42, item.id
      assert_equal "Facture FVE", item.type_de_document
      assert_equal "FA-2024-001", item.ndeg_document
      assert_equal "1500.00", item.montant_ht
      assert_equal Date.new(2024, 1, 1), item.date
    end

    def test_ignores_unknown_fields
      data = {
        "Id" => 1,
        "Fields" => [
          { "FieldName" => "UNKNOWN_FIELD", "Item" => "value" }
        ]
      }

      item = Item.new(data)
      assert_nil item.ndeg_document
    end

    def test_all_fields_accessible
      Item::FIELDS.each do |field|
        item = Item.new("Id" => 1, "Fields" => [])
        assert_respond_to item, field.downcase
        assert_respond_to item, "#{field.downcase}="
      end
    end
  end
end
