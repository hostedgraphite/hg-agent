# A build environment for the Hosted Graphite agent.
# Because we use PyInstaller, we need to build against the oldest glibc we
# intend to support: that's 2.28, available in AlmaLinux 8 (RHEL 8 family).
FROM almalinux:8
MAINTAINER docker@hostedgraphite.com

ADD data /data/

# Install required packages including packages for Python3 installation
RUN dnf -y update && \
    dnf -y groupinstall development && \
    dnf -y install openssl-devel bzip2-devel libffi-devel xz-devel wget

# Build & install a modern Python
RUN wget https://www.python.org/ftp/python/3.12.16/Python-3.12.16.tgz && \
    tar xzf Python-3.12.16.tgz && \
    cd Python-3.12.16 && \
    ./configure --enable-optimizations --enable-shared && \
    make altinstall

# Add link for python3
RUN ln -sfn /usr/local/bin/python3.12 /usr/bin/python3

# Add /usr/local/lib to ld.so's path.
RUN cp /data/usrlocal.conf /etc/ld.so.conf.d && ldconfig -v

# Get pip and virtualenv up and running.
RUN ln -sfn /usr/local/bin/pip3.12 /usr/bin/pip
RUN /usr/bin/pip install virtualenv
