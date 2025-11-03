# Whoami Example Service

This is an example service that demonstrates how to add a service to the docker-compose configuration with Traefik routing.

## What is Whoami?

Whoami is a simple HTTP service that returns information about the incoming request. It's useful for testing and verifying that your Traefik configuration is working correctly.

## Configuration

The service is already configured in the main `docker-compose.yml` file with:

- Automatic HTTPS redirect
- Let's Encrypt SSL certificate
- Access via `whoami.${DOMAIN}`

## Adding Your Own Services

To add a new service:

1. Create a directory under `services/` for your application
2. Add your service configuration to the main `docker-compose.yml`
3. Configure Traefik labels similar to the whoami example:

```yaml
  myservice:
    image: myapp:latest
    container_name: myservice
    restart: unless-stopped
    networks:
      - web
    labels:
      - "traefik.enable=true"
      - "traefik.http.routers.myservice.entrypoints=http"
      - "traefik.http.routers.myservice.rule=Host(`myservice.${DOMAIN:-localhost}`)"
      - "traefik.http.middlewares.myservice-https-redirect.redirectscheme.scheme=https"
      - "traefik.http.routers.myservice.middlewares=myservice-https-redirect"
      - "traefik.http.routers.myservice-secure.entrypoints=https"
      - "traefik.http.routers.myservice-secure.rule=Host(`myservice.${DOMAIN:-localhost}`)"
      - "traefik.http.routers.myservice-secure.tls=true"
      - "traefik.http.routers.myservice-secure.tls.certresolver=cloudflare"
      - "traefik.http.routers.myservice-secure.service=myservice"
      - "traefik.http.services.myservice.loadbalancer.server.port=80"
```

## Testing

Once running, you can test the service:

```bash
curl https://whoami.yourdomain.com
```

You should see output similar to:
```
Hostname: abc123def456
IP: 172.18.0.3
RemoteAddr: 172.18.0.2:12345
GET / HTTP/1.1
Host: whoami.yourdomain.com
...
```
