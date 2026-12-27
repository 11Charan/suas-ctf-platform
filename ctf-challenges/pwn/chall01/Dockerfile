FROM ubuntu:22.04

RUN apt-get update && apt-get install -y socat \
    && rm -rf /var/lib/apt/lists/*

RUN useradd -m ctf

WORKDIR /home/ctf

RUN mkdir -p /home/ctf/deliverables

COPY flag.txt /home/ctf/flag.txt
COPY deliverables/legacy_maintenance /home/ctf/deliverables/legacy_maintenance

RUN chmod 755 /home/ctf/deliverables/legacy_maintenance \
    && chmod 444 /home/ctf/flag.txt \
    && chown -R root:root /home/ctf

USER ctf

EXPOSE 9001

CMD ["socat", "TCP-LISTEN:1337,reuseaddr,fork", "EXEC:/home/ctf/deliverables/legacy_maintenance"]