<#
Script per eseguire la build e il deploy del Container via ACR Tasks
Sostituisce GCP Cloud Build
#>

param (
    [string]$ResourceGroup = "rg-monitor-bot-XXXXXX", # Sostituire con il vero nome (vedi output terraform)
    [string]$AcrName       = "crmonitorbotXXXXXX"     # Sostituire con il vero nome (vedi output terraform)
)

Write-Host "Avvio ACR Build per l'immagine monitor-bot:latest..."
az acr build --registry $AcrName --image monitor-bot:latest .

Write-Host "Aggiornamento Azure Container App Web..."
az containerapp update `
    --name ca-monitor-bot-web `
    --resource-group $ResourceGroup `
    --image "$AcrName.azurecr.io/monitor-bot:latest"

Write-Host "Aggiornamento Azure Container App Job (Pipeline)..."
az containerapp job update `
    --name caj-monitor-bot-pipe `
    --resource-group $ResourceGroup `
    --image "$AcrName.azurecr.io/monitor-bot:latest"

Write-Host "Deploy completato!"
