# Downloads the Olist dataset from Kaggle into data\olist (only needed if the CSVs are not already there).
Set-Location (Join-Path $PSScriptRoot "..")
if ((Get-ChildItem data\olist\*.csv -ErrorAction SilentlyContinue).Count -eq 9) { Write-Host "data\olist already has the 9 CSV files."; exit 0 }
$zip = Join-Path $env:TEMP "olist.zip"
try {
  Invoke-WebRequest -Uri "https://www.kaggle.com/api/v1/datasets/download/olistbr/brazilian-ecommerce" -OutFile $zip
  Expand-Archive -Path $zip -DestinationPath data\olist -Force
  Remove-Item $zip
  Get-ChildItem data\olist\*.csv | Select-Object Name
} catch {
  Write-Host "Automatic download failed. Download it by hand (free Kaggle account):"
  Write-Host "  https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce"
  Write-Host "then unzip the 9 CSV files into data\olist\"
  exit 1
}
