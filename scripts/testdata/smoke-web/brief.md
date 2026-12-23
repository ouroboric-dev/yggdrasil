# Brief: a studio's own site

Example Studio wants a small public site: a home page and an About page. The home page lists the titles of the stories
that a separate app of another party serves.

- The home page shows the heading `Example Studio`, a line that says what the studio does, and the story titles. When
  the service does not answer, the page says so and stays readable.
- The About page, at `/about`, says who works at the studio.

The stories come from a public, read-only API that the other party runs at `https://stories.example.org`, with no key.
Its contract:

```yaml
openapi: 3.1.0
info: { title: stories, description: The stories of an outside service., version: "1" }
servers:
  - url: https://stories.example.org
paths:
  /api/stories:
    get:
      operationId: listStories
      summary: List the stories
      tags: [stories]
      responses:
        "200":
          description: The stories.
          content:
            application/json:
              schema: { type: array, items: { type: string } }
              example: ["A wedding by the sea"]
```

Nothing else: no forms, no accounts, no data of its own.
