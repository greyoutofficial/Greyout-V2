#!/usr/bin/env bash
cd "$(dirname "$0")"
echo "Starting GreyOut Website & WebApp Server on http://localhost:8080 ..."
(sleep 1 && open "http://localhost:8080/") &
node server.js
