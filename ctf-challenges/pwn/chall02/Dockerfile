FROM ubuntu:22.04

RUN apt-get update && apt-get install -y socat && rm -rf /var/lib/apt/lists/*

RUN useradd -m ctf

WORKDIR /home/ctf

RUN mkdir -p /home/ctf/deliverables

COPY flag.txt /home/ctf/flag.txt
COPY deliverables/leaked_memo /home/ctf/deliverables/leked_memo

RUN chmod 755 /home/ctf/deliverables/leaked_memo && chmod 444 /home/ctf/flag.txt && chown -R root:root /home/ctf

USER ctf

EXPOSE 9002

CMD ["socat", "TCP-LISTEN:9002,reuseaddr,fork", "EXEC:/home/ctf/deliverables/legacy_maintenance"]