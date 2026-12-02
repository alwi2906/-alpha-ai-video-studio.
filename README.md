# AI VIDEO EXECUTOR

Android text-to-video application with a FastAPI backend.

## MVP workflow
1. User enters a text idea in the Android app.
2. Backend creates an Indonesian storyboard.
3. Backend generates moving video clips for each scene.
4. Edge TTS creates Indonesian narration.
5. FFmpeg combines clips, voice-over and subtitles into MP4.
6. Android downloads, previews and shares the MP4.

## Backend deployment
Deploy this repository's \`render.yaml\` as a Render Blueprint. Set \`POLLINATIONS_API_KEY\` in the service environment. The current Pollinations API requires a key and may incur usage charges; check provider pricing and balance before generating videos.

Health endpoint: \`/health\`

## Android build
GitHub Actions builds a release APK on pushes to \`main\` or manual workflow dispatch.

After the backend is deployed, update the build command to include:
\`\`\`bash
flutter build apk --release --dart-define=API_BASE_URL=https://YOUR-SERVICE.onrender.com
\`\`\`

## Important
This is an MVP integration. Video generation depends on external model availability, model limits and account balance. Never publish API keys in source code.
