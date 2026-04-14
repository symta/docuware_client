# DocuWare Client

Client Ruby pour l'API DocuWare Platform, avec authentification OAuth2.

## Installation

Ajoutez la gem à votre `Gemfile` :

```ruby
gem 'docu_ware'
```

Puis exécutez :

```bash
bundle install
```

## Configuration

```ruby
DocuWare.configuration do |config|
  config.base_url             = ENV['DOCUWARE_BASE_URL']
  config.identity_service_url = ENV['DOCUWARE_IDENTITY_SERVICE_URL']
  config.username             = ENV.fetch('DOCUWARE_USERNAME', nil)
  config.password             = ENV.fetch('DOCUWARE_PASSWORD', nil)
  config.client_id            = ENV.fetch('DOCUWARE_CLIENT_ID', 'docuware.platform.net.client')
  config.cache                = Rails.cache
  config.logger               = Rails.logger
end
```

| Option | Description | Obligatoire |
|---|---|---|
| `base_url` | URL de votre instance DocuWare (ex: `https://mon-org.docuware.cloud`) | Oui |
| `identity_service_url` | URL du service d'identité OAuth2. Si omis, il est auto-détecté via la plateforme. | Non |
| `username` | Nom d'utilisateur DocuWare | Oui |
| `password` | Mot de passe DocuWare | Oui |
| `client_id` | Client ID OAuth2 (défaut : `docuware.platform.net.client`) | Non |
| `cache` | Objet cache pour stocker le token (doit répondre à `read` / `write`, ex: `Rails.cache`) | Non |
| `logger` | Logger (doit répondre à `info` / `error`, ex: `Rails.logger`) | Non |
| `token_expiry` | Durée de cache du token en secondes (défaut : `3000`, soit 50 min) | Non |

## Utilisation

```ruby
client = DocuWare::Client.new
```

### Authentification

L'authentification est automatique au premier appel API. Vous pouvez aussi la déclencher manuellement :

```ruby
client.authenticate!
```

Le token obtenu est mis en cache selon la durée configurée via `token_expiry`.

### Lister les armoires (File Cabinets)

```ruby
cabinets = client.file_cabinets
cabinets.each do |cabinet|
  puts "#{cabinet['Id']} - #{cabinet['Name']}"
end
```

### Lister les documents d'une armoire

```ruby
result = client.documents(cabinet_id, page: 0, per_page: 50)
result['Items'].each do |doc|
  puts doc['Title']
end
```

### Rechercher des documents

```ruby
result = client.search_documents(cabinet_id, {
  'TYPE_DE_DOCUMENT' => 'Facture',
  'NDEG_COMMANDE'    => '12345'
}, per_page: 20)
```

Le dialogue de recherche par défaut est auto-détecté. Vous pouvez en spécifier un :

```ruby
result = client.search_documents(cabinet_id, conditions, dialog_id: 'mon-dialog-id')
```

### Détails d'un document

```ruby
details = client.document_details(cabinet_id, document_id)
```

### Télécharger un document

```ruby
content = client.download_document(cabinet_id, document_id)
File.write('document.pdf', content)
```

### Modèle Item

La classe `DocuWare::Item` permet de mapper les champs d'un document DocuWare :

```ruby
item = DocuWare::Item.new(document_data)
item.type_de_document
item.ndeg_document
item.date
```

## Gestion des erreurs

```ruby
begin
  client.file_cabinets
rescue DocuWare::Client::AuthenticationError => e
  # Erreur d'authentification OAuth2
rescue DocuWare::Client::RequestError => e
  # Erreur lors d'un appel API
end
```

## Licence

MIT
