# website

The public site: <https://vantera-van.vercel.app>. Static HTML, no build step, no
JavaScript. `vercel.json` turns `terms.html` into `/terms`, which is the URL
`lib/app/brand.dart` sends the app to.

## Deploy

```bash
npm i -g vercel      # once
cd website
vercel link          # project name: vantera-van
vercel --prod
```

Or point a Vercel Git integration at this repo with **Root Directory =
`website`** and Framework Preset = **Other**. Every push to `main` then ships.

## The pages the stores check

| URL | Required by |
| --- | --- |
| `/privacy` | App Store and Play, before review |
| `/terms` | App Store and Play, before review |
| `/support` | App Store listing's support URL |
| `/delete-account` | Play's account-deletion URL requirement |
| `/licenses` | ODbL attribution for OpenStreetMap data |

## Editing

Header and footer are duplicated across five files on purpose — five copies of
twelve lines is cheaper than a build step. If a sixth page arrives and the
duplication starts to hurt, that is the moment to reach for a generator, not
before.

Facts in the legal pages are drawn from the code, not from a template:
`workers/schema.sql` (what the server can hold), `tool/check_no_position_egress.dart`
(the coordinate gate), `lib/analytics/analytics.dart` (opt-in consent),
ADRs 0018, 0019, 0021 and 0022. If any of those change, the privacy policy is
wrong until it is edited.
