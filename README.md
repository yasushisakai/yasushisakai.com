# yasushisakai.com

## Standalone project sites

Place a site's public files in `priv/static/projects/<slug>/`, with an
`index.html`. It is served directly at `/projects/<slug>/`, without a Phoenix
layout or a project-specific backend. Use relative asset URLs such as
`style.css` and `assets/image.png` (not `/style.css`).
Directory URLs without a trailing slash redirect to the slash form.
Nested directories can also have their own `index.html`; missing files return
404 (there is no SPA fallback).

Example: `/projects/learning_to_lean/`.

All non-hidden files in these directories are public, including source Markdown
and README files. Do not place secrets or private material here. Only publish
trusted HTML/JavaScript: projects share the main website's origin.

### Visit counters

Run `mix ecto.migrate` before serving projects. Successful HTML GET requests
(200 or revalidated 304) increment `project_visits`, aggregated by project and
IP address, with a last-visited timestamp. Assets, HEAD requests, redirects, and
404s do not count. Reloads and bots count; these are page views, not unique
people. Database errors are logged without preventing static delivery.

On Fly.io, the runtime configuration trusts `Fly-Client-IP` only when
`FLY_APP_NAME` is set in production. Other environments use the socket peer IP
and ignore forwarded headers. This assumes requests reach the app through Fly's
proxy; do not enable this trust on a publicly accessible direct backend.

Summary query (views and distinct IPs):

```sql
SELECT project, SUM(count) AS views, COUNT(*) AS distinct_ips
FROM project_visits
GROUP BY project
ORDER BY views DESC;
```

Raw IP addresses are stored persistently. Shared addresses are not distinct
people, and changing addresses can overcount. Review privacy disclosure and
retention requirements before deployment.

Tests: `mix test test/yasushisakai_com_web/plugs/projects_test.exs`.
