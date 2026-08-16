<#
  pro-code-conventions skill - 技术栈检测脚本
  用法: powershell -ExecutionPolicy Bypass -File detect-stack.ps1 [项目根目录]
  不传参数则检测当前目录。输出: 检测到的技术栈 + 应读取的规范文件 + 验证命令。
#>
param([string]$ProjectRoot = ".")

if (-not (Test-Path -LiteralPath $ProjectRoot)) {
    Write-Error "项目路径不存在: $ProjectRoot"
    exit 1
}

$files = Get-ChildItem -LiteralPath $ProjectRoot -Recurse -Depth 3 -File -ErrorAction SilentlyContinue |
    Where-Object { $_.FullName -notmatch '\\(node_modules|bin|obj|dist|target|\.git|\.vs|\.idea)\\' }

$hasCSharp = $files | Where-Object { $_.Name -like "*.sln" -or $_.Name -like "*.csproj" -or $_.Name -eq "Program.cs" } | Select-Object -First 1
$hasMaven  = $files | Where-Object { $_.Name -eq "pom.xml" } | Select-Object -First 1
$hasGradle = $files | Where-Object { $_.Name -like "build.gradle*" -or $_.Name -like "settings.gradle*" } | Select-Object -First 1
$hasJava   = if ($hasMaven -or $hasGradle) { $true } else {
    $files | Where-Object { $_.FullName -match 'src[\\/]main[\\/]java[\\/].*\.java$' } | Select-Object -First 1
}
$hasFrontend = $files | Where-Object { $_.Name -eq "package.json" -or $_.Name -eq "tsconfig.json" -or
    $_.Name -like "vite.config.*" -or $_.Name -like "next.config.*" -or $_.Name -like "nuxt.config.*" } | Select-Object -First 1

Write-Host "=== pro-code-conventions: 技术栈检测 ($ProjectRoot) ==="
$detected = $false

if ($hasCSharp) {
    $detected = $true
    Write-Host "`n[C#/.NET] 命中文件: $($hasCSharp.FullName)"
    Write-Host "  应读规范: references/csharp.md + references/workflow.md"
    Write-Host "  验证命令: dotnet build; dotnet test; dotnet format --verify-no-changes"
}

if ($hasJava) {
    $detected = $true
    $buildTool = if ($hasGradle) { "Gradle" } else { "Maven" }
    Write-Host "`n[Java/Spring Boot] 构建工具: $buildTool"
    if ($hasMaven) { Write-Host "  命中文件: $($hasMaven.FullName)" }
    if ($hasGradle) { Write-Host "  命中文件: $($hasGradle.FullName)" }
    Write-Host "  应读规范: references/java.md + references/workflow.md"
    if ($hasGradle) {
        Write-Host "  验证命令: ./gradlew compileJava; ./gradlew test; ./gradlew check"
    } else {
        Write-Host "  验证命令: mvn -q compile; mvn test; mvn verify (有 Checkstyle 时)"
    }
}

if ($hasFrontend) {
    $detected = $true
    Write-Host "`n[前端 TypeScript/React/Vue] 命中文件: $($hasFrontend.FullName)"
    Write-Host "  应读规范: references/frontend.md + references/workflow.md"
    Write-Host "  验证命令: npm run typecheck; npm run lint; npm test; npm run build"
}

if (-not $detected) {
    Write-Host "`n未识别到 C#/.NET、Java、前端 的典型文件（.sln/.csproj/pom.xml/build.gradle/package.json/tsconfig.json）。"
    Write-Host "请确认参数是否为项目根目录，或手工判断技术栈后读取对应 references/*.md。"
}

Write-Host "`n复杂任务补充: references/understanding.md (理解与检索) / references/execution.md (闭环与安全)"
Write-Host "           references/refactoring.md (全局重构) / references/architecture.md (架构评审)"
Write-Host "           references/optimization.md (性能优化)"
