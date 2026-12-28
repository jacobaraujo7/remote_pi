# Testing APIs in .http files

Use `{{name}}` to insert a value. An initial variable can supply the entire
base URL. In a path segment, query or form field, separators inside a variable
are data. For example, `{{item}}` below becomes `tools%2Fblue%20kit`.

```http
@baseUrl = https://example.test
@item = tools/blue kit
@secret = a+b&c=42

POST {{baseUrl}}
  /items/{{item}}
  ?filter=São Paulo
  &tag=one
  &tag=two
Content-Type: application/x-www-form-urlencoded

grant_type=client_credentials
&client_secret={{secret}}
&scope=read write
```

Place path and query continuations directly below the request line, before
headers. Separate the body with a blank line. Form fields can start on new
lines with or without a leading `&`. Valid percent escapes such as `%2F`
survive preparation. In query and form fields, a written `+` keeps its meaning as a space.
Use a variable for a literal `+`, a literal `&` in a value or a
literal `#` in a query. JSON, XML and imported files keep their body format.

## Faker

Type `{{faker.` in a request or `faker.` in a script for suggestions.
Each direct use generates a value. Declare an `@variable` to reuse a
generated value across fields in one execution.

```http
@id = {{faker.uuid}}

< {%
  request.variables.set("email", faker.internet.email());
%}
POST https://example.test/users/{{id}}
Content-Type: application/json
X-Request-ID: {{id}}

{
  "id": "{{id}}",
  "name": "{{faker.person.fullName}}",
  "email": "{{email}}",
  "phone": "{{faker.phone.number}}",
  "active": {{faker.datatype.boolean}},
  "score": {{faker.number.int}}
}
```

Interpolation inserts text. For arbitrary strings that need JSON escaping,
use `JSON.stringify` in a pre-request script and insert the result without
additional quotes. Phone numbers use Faker's US patterns.
