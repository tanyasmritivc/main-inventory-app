#!/bin/sh
# The findez SSH host is the existing operator connection to the API service.
exec ssh -t findez 'watch -n 5 -- python3 ~/findez/backend/scripts/search_performance.py'
