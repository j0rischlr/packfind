FROM archlinux:base

RUN pacman -Syu --noconfirm && \
    pacman -S --noconfirm --needed base-devel git sudo fzf python expect flatpak

RUN useradd -m -u 1000 builder && \
    printf 'builder ALL=(ALL) NOPASSWD: ALL\n' > /etc/sudoers.d/builder && \
    chmod 440 /etc/sudoers.d/builder

USER builder
WORKDIR /home/builder

RUN git clone --depth 1 https://aur.archlinux.org/yay-bin.git && \
    cd yay-bin && makepkg -si --noconfirm && \
    rm -rf /home/builder/yay-bin

RUN git clone --depth 1 https://aur.archlinux.org/paru-bin.git && \
    cd paru-bin && makepkg -si --noconfirm && \
    rm -rf /home/builder/paru-bin

USER builder
WORKDIR /home/builder
