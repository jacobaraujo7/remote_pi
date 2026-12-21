# `.cyq` query files

Cypher (Neo4j) with a comment frontmatter the app and the CLI understand:

```cypher
// db: graph
// params: {"min": 30}
MATCH (p:Person)-[:FOLLOWS]->(o)
WHERE p.age > $min
RETURN p.name AS person, o.name AS follows
LIMIT 25;
```

`// db:` names a Neo4j connection from `.cockpit/databases.json`
(`cockpit db list`); `// params:` is a one-line JSON object with the named
parameters (`$min`). The app shows the file as a query tab with the result
grid (nodes and relationships compact, full JSON on hover or in the JSON view)
and re-runs it on every save; `cockpit neo4j run <file.cyq>` runs it from a
terminal (one JSON line). **Alias every column with `AS`**: the connector
returns columns alphabetically, not in `RETURN` order. Connections are
read-only for agents by default; see cockpit-db. Comment lines use `//`.
