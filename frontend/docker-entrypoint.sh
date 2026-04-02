#!/bin/sh
API_URL="${REACT_APP_API_URL:-http://localhost:5000}"
echo "window.API_BASE_URL = '$API_URL';" > /app/build/config.js
exec serve -s build -l 3000
