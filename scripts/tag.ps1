param(
    [Parameter(Mandatory = $true)]
    [string]$version,
    [switch]$delete,
    [switch]$push
)

function IsValidVersion($v) {
    return $v -match '^\d+\.\d+\.\d+(\.\d+)?$'
}

function TagExistsLocal($tagName) {
    $localTags = @(git tag)
    if ($LASTEXITCODE -ne 0) {
        throw "Falha ao consultar as tags locais (código $LASTEXITCODE)."
    }

    return $localTags -contains $tagName
}

function TagExistsRemote($tagName) {
    $remoteTags = @(git ls-remote --tags origin "refs/tags/$tagName")
    if ($LASTEXITCODE -ne 0) {
        throw "Falha ao consultar as tags remotas (código $LASTEXITCODE)."
    }

    return $remoteTags.Count -gt 0
}

function CreateSignedTag($v) {
    $tagName = "v$v"
    $tagMessage = "Release version $v"

    if (TagExistsLocal $tagName) {
        Write-Warning "[WARNING] A tag local '$tagName' já existe. Use -delete para removê-la ou informe uma nova versão."
        return $false
    }

    try {
        git tag -s $tagName -m $tagMessage
        if ($LASTEXITCODE -ne 0) {
            throw "git tag -s falhou com código $LASTEXITCODE."
        }

        Write-Host "[SUCCESS] Tag '$tagName' criada e assinada com sucesso." -ForegroundColor Green
        return $true
    }
    catch {
        Write-Warning "[WARNING] Falha ao assinar a tag '$tagName'."
        $choice = Read-Host "Deseja tentar com outra versão (r) ou forçar criação sem assinatura (f)? [r/f]"
        if ($choice -match '^[rR]$') {
            $newVersion = Read-Host "Informe nova versão (formato X.X.X ou X.X.X.X)"
            if (IsValidVersion($newVersion)) {
                return CreateSignedTag $newVersion
            }
            else {
                Write-Error "[ERROR] Versão inválida. Encerrando."
                exit 1
            }
        }
        elseif ($choice -match '^[fF]$') {
            git tag $tagName -m $tagMessage
            Write-Host "[WARNING] Tag '$tagName' criada sem assinatura."
            return $true
        }
        else {
            Write-Error "[ERROR] Opção inválida. Encerrando."
            exit 1
        }
    }
}

function PushTag($v) {
    $tagName = "v$v"

    if (TagExistsRemote $tagName) {
        Write-Warning "[WARNING] A tag remota '$tagName' já existe."
        return $false
    }

    try {
        git push origin $tagName
        if ($LASTEXITCODE -ne 0) {
            throw "git push falhou com código $LASTEXITCODE."
        }

        Write-Host "[SUCCESS] Tag '$tagName' enviada ao repositório remoto com sucesso." -ForegroundColor Green
        return $true
    }
    catch {
        Write-Error "[ERROR] Falha ao enviar a tag '$tagName'."
        return $false
    }
}

function DeleteRemoteTag($v) {
    $tagName = "v$v"
    if (-not (TagExistsRemote $tagName)) {
        Write-Host "[INFO] A tag remota '$tagName' não existe; nada a remover."
        return $true
    }

    try {
        git push origin --delete $tagName
        if ($LASTEXITCODE -ne 0) {
            throw "git push --delete falhou com código $LASTEXITCODE."
        }

        Write-Host "[SUCCESS]  Tag remota '$tagName' removida com sucesso." -ForegroundColor Green
        return $true
    }
    catch {
        Write-Warning "[WARNING] Falha ao remover a tag remota '$tagName'. Ela pode não existir."
        return $false
    }
}

function DeleteLocalTag($v) {
    $tagName = "v$v"
    if (-not (TagExistsLocal $tagName)) {
        Write-Host "[INFO] A tag local '$tagName' não existe; nada a remover."
        return $true
    }

    try {
        git tag -d $tagName
        if ($LASTEXITCODE -ne 0) {
            throw "git tag -d falhou com código $LASTEXITCODE."
        }

        Write-Host "[SUCCESS] Tag local '$tagName' removida com sucesso." -ForegroundColor Green
        return $true
    }
    catch {
        Write-Warning "[WARNING] Falha ao remover a tag local '$tagName'. Ela pode não existir."
        return $false
    }
}

# Execução principal
if (-not (IsValidVersion $version)) {
    Write-Error "[ERROR] Versão inválida. Use o formato X.X.X ou X.X.X.X"
    exit 1
}

$tagName = "v$version"

if ($push -and $delete) {
    Write-Host "[INFO] Modo combinado: deletando e recriando a tag '$tagName' ..." -ForegroundColor Cyan
    if (-not (DeleteRemoteTag $version) -or -not (DeleteLocalTag $version)) {
        Write-Error "[ERROR] Não foi possível remover a tag '$tagName'."
        exit 1
    }

    if (-not (CreateSignedTag $version)) {
        exit 1
    }
    if (-not (PushTag $version)) {
        exit 1
    }
    Exit 0;
}

if ($push) {
    if (CreateSignedTag $version) {
        if (-not (PushTag $version)) {
            exit 1
        }
    }
    else {
        exit 1
    }
    Exit 0;
}
if ($delete) {
    DeleteRemoteTag $version | Out-Null
    DeleteLocalTag $version | Out-Null
    Exit 0;
}

Write-Error '[ERROR] Operação inválida. Use -push, -delete ou ambos para especificar a ação desejada.'
exit 1
