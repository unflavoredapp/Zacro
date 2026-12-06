# OpenRealm / LastLight game server (UDP :5000)
FROM mcr.microsoft.com/dotnet/sdk:9.0 AS build-env
WORKDIR /app

COPY LastLight.Common/ ./LastLight.Common/
COPY LastLight.Server/ ./LastLight.Server/

RUN dotnet restore LastLight.Server/LastLight.Server.csproj
RUN dotnet publish LastLight.Server/LastLight.Server.csproj -c Release -o out

FROM mcr.microsoft.com/dotnet/runtime:9.0
WORKDIR /app

COPY --from=build-env /app/out .
# Game data (rooms, maps, items) — also copied via csproj, but ensure present
COPY LastLight.Common/Data/ ./Data/

EXPOSE 5000/udp
ENTRYPOINT ["dotnet", "LastLight.Server.dll"]
