#!/bin/sh
set -e

# Generate config.js from environment variables
cat > /usr/share/nginx/html/config.js <<EOF
export const API_KEY = '${API_KEY:-openai-key-here}';
export const CLAUDE_API_KEY = '${CLAUDE_API_KEY:-anthropic-ai-key}';
export const MDAPI_URL = '${MDAPI_URL:-https://example.com/api}';
EOF

echo "Generated config.js with environment variables"
echo "MDAPI_URL: ${MDAPI_URL:-https://example.com/api}"

# Execute the main command (nginx)
exec "$@"
