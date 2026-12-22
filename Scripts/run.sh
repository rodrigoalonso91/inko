#!/bin/bash
source "$(dirname "$0")/env.sh"
./Scripts/build.sh
open "$ROOT/.build/Debug/Inko.app"
