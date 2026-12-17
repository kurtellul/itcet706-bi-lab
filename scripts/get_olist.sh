#!/usr/bin/env bash
# Downloads the Olist dataset from Kaggle into data/olist (only needed if the CSVs are not already there).
set -e
cd "$(dirname "$0")/.."
if [ "$(ls data/olist/*.csv 2>/dev/null | wc -l)" -eq 9 ]; then echo "data/olist already has the 9 CSV files."; exit 0; fi
url="https://www.kaggle.com/api/v1/datasets/download/olistbr/brazilian-ecommerce"
echo "Downloading from Kaggle..."
if curl -fL -o /tmp/olist.zip "$url" && unzip -o -q /tmp/olist.zip -d data/olist; then
  rm -f /tmp/olist.zip; ls -1 data/olist/*.csv
else
  echo "Automatic download failed. Download it by hand (free Kaggle account):"
  echo "  https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce"
  echo "then unzip the 9 CSV files into data/olist/"
  exit 1
fi
