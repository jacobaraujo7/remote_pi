# `.cyq` query files

Cypher for Neo4j or Grafeo with a comment frontmatter the app and the CLI understand:

```cypher
// db: graph
// params: {"min": 30}
MATCH (p:Person)-[:FOLLOWS]->(o)
WHERE p.age > $min
RETURN p.name AS person, o.name AS follows
LIMIT 25;
```

`// db:` names a Neo4j or Grafeo connection from `.cockpit/databases.json`
(`cockpit db list`); `// params:` is a one-line JSON object with the named
parameters (`$min`). The app shows the file as a query tab with the result
grid (nodes and relationships compact, full JSON on hover or in the JSON view)
and re-runs it on every save; `cockpit cypher run <file.cyq>` runs it from a
terminal (one JSON line). **Alias every column with `AS`**. Neo4j returns
columns alphabetically. Grafeo keeps `RETURN` order. Agent access defaults
to read-only. See cockpit-db for permissions. Comment lines use `//`.
