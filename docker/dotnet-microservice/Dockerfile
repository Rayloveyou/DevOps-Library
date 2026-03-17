FROM mcr.microsoft.com/dotnet/aspnet:9.0.11 AS base
RUN apt-get update && apt-get install -y ffmpeg && rm -rf /var/lib/apt/lists/*
WORKDIR /app
EXPOSE 8080

FROM mcr.microsoft.com/dotnet/sdk:9.0.308 AS build
ARG BUILD_CONFIGURATION=Release
WORKDIR /src

COPY ["Directory.Build.props", "."]
COPY ["Directory.Packages.props", "."]

COPY ["src/Common/Common.API/Common.API.csproj", "src/Common/Common.API/"]
COPY ["src/Common/Common.Application/Common.Application.csproj", "src/Common/Common.Application/"]
COPY ["src/Common/Common.Contracts/Common.Contracts.csproj", "src/Common/Common.Contracts/"]
COPY ["src/Common/Common.Domain/Common.Domain.csproj", "src/Common/Common.Domain/"]
COPY ["src/Common/Common.Excel/Common.Excel.csproj", "src/Common/Common.Excel/"]
COPY ["src/Common/Common.FileService/Common.FileService.csproj", "src/Common/Common.FileService/"]
COPY ["src/Common/Common.HisStandard/Common.HisStandard.csproj", "src/Common/Common.HisStandard/"]
COPY ["src/Common/Common.Infrastructure/Common.Infrastructure.csproj", "src/Common/Common.Infrastructure/"]
COPY ["src/Common/Common.Logging/Common.Logging.csproj", "src/Common/Common.Logging/"]
COPY ["src/Common/Common.OpenApi/Common.OpenApi.csproj", "src/Common/Common.OpenApi/"]
COPY ["src/Common/Common.Pdf/Common.Pdf.csproj", "src/Common/Common.Pdf/"]
COPY ["src/Common/Common.Service/Common.Service.csproj", "src/Common/Common.Service/"]
COPY ["src/Common/Common.Utils/Common.Utils.csproj", "src/Common/Common.Utils/"]
COPY ["src/Common/Shared.Localization/Shared.Localization.csproj", "src/Common/Shared.Localization/"]
COPY ["src/HisIntegration/HisIntegration.Core/HisIntegration.Core.csproj", "src/HisIntegration/HisIntegration.Core/"]
COPY ["src/HisIntegration/HisIntegration.Hsdt/HisIntegration.Hsdt.csproj", "src/HisIntegration/HisIntegration.Hsdt/"]
COPY ["src/HisIntegration/HisIntegration.Leopard/HisIntegration.Leopard.csproj", "src/HisIntegration/HisIntegration.Leopard/"]
COPY ["src/HisIntegration/HisIntegration.Utils/HisIntegration.Utils.csproj", "src/HisIntegration/HisIntegration.Utils/"]
COPY ["src/RIS/RIS.API/RIS.API.csproj", "src/RIS/RIS.API/"]
COPY ["src/RIS/RIS.Application/RIS.Application.csproj", "src/RIS/RIS.Application/"]
COPY ["src/RIS/RIS.Contracts/RIS.Contracts.csproj", "src/RIS/RIS.Contracts/"]
COPY ["src/RIS/RIS.Domain/RIS.Domain.csproj", "src/RIS/RIS.Domain/"]
COPY ["src/RIS/RIS.Infrastructure/RIS.Infrastructure.csproj", "src/RIS/RIS.Infrastructure/"]

RUN --mount=type=cache,id=nuget,target=/root/.nuget/packages \
    dotnet restore "src/RIS/RIS.API/RIS.API.csproj"

COPY . .
WORKDIR "/src/src/RIS/RIS.API"

FROM build AS publish
ARG BUILD_CONFIGURATION=Release
ARG DOTNET_CLI_TELEMETRY_OPTOUT=true
RUN --mount=type=cache,id=nuget,target=/root/.nuget/packages \
    dotnet publish "./RIS.API.csproj" -c $BUILD_CONFIGURATION -o /app/publish /p:UseAppHost=false

FROM base AS final
WORKDIR /app
COPY --from=publish /app/publish .

# Create Logs directory and set ownership to app user
RUN mkdir -p /app/Logs && chown -R app:app /app/Logs

# Switch to app user
USER app

ENTRYPOINT ["dotnet", "RIS.API.dll"]
