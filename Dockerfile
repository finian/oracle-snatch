# --- build stage: install deps, then drop the ~180 OCI service clients we never use
FROM python:3.12-slim AS build

COPY requirements.txt /tmp/
RUN pip install --no-cache-dir --no-compile --prefix=/install -r /tmp/requirements.txt

# snatch.py only talks to Compute/VirtualNetwork (oci.core) and Identity.
# dns / object_storage / work_requests are imported by the SDK's own helpers.
# Everything else listed as a service in oci/__init__.py is removed; the
# SDK's infrastructure modules (auth, config, signer, _vendor, ...) stay.
ARG OCI_KEEP="core identity dns object_storage work_requests"
COPY docker/prune_oci.py /tmp/
RUN python3 /tmp/prune_oci.py
RUN python3 -m compileall -q /install/lib/python3.12/site-packages

# --- runtime stage
FROM python:3.12-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    OCI_PYTHON_SDK_NO_SERVICE_IMPORTS=1 \
    HOME=/home/snatch \
    ORACLE_SNATCH_CONFIG=/app/config.env \
    ORACLE_SNATCH_RESULT=/data/snatched.json

RUN useradd --uid 1000 --create-home --home-dir /home/snatch snatch \
    && mkdir -p /data && chown snatch:snatch /data

COPY --from=build /install /usr/local
WORKDIR /app
COPY snatch.py .

USER snatch
VOLUME ["/data"]
ENTRYPOINT ["python3", "/app/snatch.py"]
