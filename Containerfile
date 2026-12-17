# ==============================================================================
# Fedora Silverblue - Imagem OCI Declarativa Personalizada
# Baseada na imagem oficial do Fedora Atomic Desktops
# ==============================================================================
ARG FEDORA_MAJOR_VERSION=45
FROM quay.io/fedora-ostree-desktops/silverblue:${FEDORA_MAJOR_VERSION}

ARG FEDORA_MAJOR_VERSION=45
LABEL org.opencontainers.image.title="custom-silverblue" \
      org.opencontainers.image.description="Fedora Silverblue ${FEDORA_MAJOR_VERSION} declarativo personalizado" \
      org.opencontainers.image.vendor="reynegton"

# 1. Remover navegadores base (utilizando Firefox via Flatpak para manter isolamento)
RUN dnf -y remove firefox firefox-langpacks || true

# 2. Injetar pacotes essenciais do sistema, visual, hardware e wallpapers dinâmicos oficiais
RUN dnf -y install \
    adw-gtk3-theme \
    android-tools \
    dialog \
    distrobox \
    fastfetch \
    ffmpegthumbnailer \
    gh \
    git-lfs \
    gnome-tweaks \
    lm_sensors \
    nethogs \
    rEFInd \
    sshpass \
    steam-devices \
    sysstat \
    zsh \
    f21-backgrounds-gnome \
    f22-backgrounds-gnome \
    f23-backgrounds-gnome \
    f24-backgrounds-gnome \
    f25-backgrounds-gnome \
    f26-backgrounds-gnome \
    f27-backgrounds-gnome \
    f28-backgrounds-gnome \
    f29-backgrounds-gnome \
    f30-backgrounds-gnome \
    f31-backgrounds-gnome \
    f32-backgrounds-gnome \
    f33-backgrounds-gnome \
    f34-backgrounds-gnome \
    f35-backgrounds-gnome \
    f36-backgrounds-gnome \
    f37-backgrounds-gnome \
    f38-backgrounds-gnome \
    f39-backgrounds-gnome \
    f40-backgrounds-gnome \
    f41-backgrounds-gnome \
    f42-backgrounds-gnome \
    f43-backgrounds-gnome \
    f44-backgrounds-gnome \
    && dnf clean all

# 3. Instalar fonte MesloLGS NF (Powerlevel10k / Nerd Font) globalmente no sistema
RUN install -d -m 0755 /usr/share/fonts/meslo-lgs-nf && \
    curl -fsSL -o "/usr/share/fonts/meslo-lgs-nf/MesloLGS NF Regular.ttf" "https://github.com/romkatv/powerlevel10k-media/raw/master/MesloLGS%20NF%20Regular.ttf" && \
    curl -fsSL -o "/usr/share/fonts/meslo-lgs-nf/MesloLGS NF Bold.ttf" "https://github.com/romkatv/powerlevel10k-media/raw/master/MesloLGS%20NF%20Bold.ttf" && \
    curl -fsSL -o "/usr/share/fonts/meslo-lgs-nf/MesloLGS NF Italic.ttf" "https://github.com/romkatv/powerlevel10k-media/raw/master/MesloLGS%20NF%20Italic.ttf" && \
    curl -fsSL -o "/usr/share/fonts/meslo-lgs-nf/MesloLGS NF Bold Italic.ttf" "https://github.com/romkatv/powerlevel10k-media/raw/master/MesloLGS%20NF%20Bold%20Italic.ttf" && \
    chmod 0644 /usr/share/fonts/meslo-lgs-nf/*.ttf && \
    fc-cache -f /usr/share/fonts/meslo-lgs-nf

# 3.1 Instalar Topgrade globalmente em /usr/bin/topgrade (binário oficial)
RUN TOPGRADE_TAG="$(curl -fsSL https://api.github.com/repos/topgrade-rs/topgrade/releases/latest | sed -n 's/.*"tag_name": *"\([^"]*\)".*/\1/p' | head -n1)" && \
    test -n "$TOPGRADE_TAG" && \
    curl -fsSL "https://github.com/topgrade-rs/topgrade/releases/download/${TOPGRADE_TAG}/topgrade-${TOPGRADE_TAG}-x86_64-unknown-linux-gnu.tar.gz" | \
    tar -xz -C /usr/bin topgrade && \
    chmod 0755 /usr/bin/topgrade

# 4. Garantir grupo adbusers para depuração Android
RUN groupadd -r adbusers || true

# 5. Copiar árvore de arquivos e customizações do sistema (rootfs)
COPY rootfs/ /

# 6. Ajustar permissões dos scripts executáveis
RUN chmod +x /usr/bin/flatpak-provisioning.sh /usr/bin/clean.sh /usr/bin/memory_clean.sh /usr/bin/chrome-pwa-wmclass-fix.sh

# 7. Compilar os esquemas GSettings do GNOME e gerar o banco Dconf do sistema
RUN glib-compile-schemas /usr/share/glib-2.0/schemas && dconf update

# 8. Desativar / Mascarar serviços desnecessários para poupar bateria e recursos
RUN systemctl mask \
    fedora-atomic-desktop-appstream-cache-refresh.service \
    ModemManager.service \
    cups.socket cups.path cups.service cups-browsed.service \
    avahi-daemon.socket avahi-daemon.service \
    pcscd.socket pcscd.service \
    auditd.service \
    passim.service

# 9. Habilitar serviços e timers essenciais de manutenção e otimização
RUN systemctl enable \
    thermald.service \
    sysstat.service \
    fstrim.timer \
    rpm-ostreed-automatic.timer \
    flatpak-provisioning.service \
    && systemctl --global enable oo7-daemon.service chrome-pwa-wmclass-fix.path chrome-pwa-wmclass-fix.service || true

# 10. Finalizar o commit do OSTree para o bootc / rpm-ostree
RUN ostree container commit
