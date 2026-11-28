# ACADEX Connect build package
This is an additive build package for the existing ACADEX repository.
## Install from Android / GitHub web
1. Download and extract this ZIP.
2. Open the ACADEX repository on GitHub.
3. Upload the contents of this package into the repository root, preserving folder paths.
4. Confirm `modules/connect/index.html` is present.
5. Open `/modules/connect/` on the deployed domain.
6. Ensure the root `config.js` contains only the Supabase publishable key, never the service-role key.
## Live database work already applied
The ACADEX Supabase project has the nine-module registry, Connect tables, RLS policies, private `acadex-connect-media` bucket and Realtime publication entries. Existing tables and student records were not dropped.
## GitHub permission note
The connected GitHub repository metadata reported `push: true`, but the GitHub Contents API rejected the attempted write with HTTP 403 `Resource not accessible by integration`. The GitHub App installation list was empty. This means the repository write integration is not currently authorized despite the metadata flag. Reinstall/reconnect the GitHub app with Contents: Read and write and Metadata: Read access.
## Current boundaries
This is not the completed nine-app production platform. It is a Connect starter frontend and deployed database foundation. Calls, stories, push notifications, voting, QR validation, and independent deployment pipelines still need implementation and tests. Direct chat initiation is disabled until a privacy-safe student directory is implemented.
