FROM neurodebian:nd24.04

RUN  export DEBIAN_FRONTEND=noninteractive && export TZ=Europe/London && apt-get  -y update &&  apt-get install  -y --no-install-recommends dcm2niix \
        make \
        cmake \
        gcc \
        g++ \
        wget \
        zip \
        gzip \
        git \
        unzip \
        python-is-python3 \
        python3-numpy \
        python3-nibabel \
        python3-pydicom \
        tzdata \
        ca-certificates


RUN ln -snf /usr/share/zoneinfo/Europe/London  /etc/localtime && dpkg-reconfigure -f noninteractive tzdata
# Download NiftyReg
#RUN cd /opt && \
# RUN cd /opt && git clone git@github.com:KCL-BMEIS/niftyreg.git niftyreg
RUN cd /opt && git clone https://github.com/KCL-BMEIS/niftyreg.git
#COPY niftyreg /opt/niftyreg

# Install NiftyReg
RUN cd /opt/niftyreg && \
    mkdir build && \
    cd build && \
    cmake \
        -D CMAKE_BUILD_TYPE=Release \
        -D CMAKE_C_COMPILER=gcc \
        -D CMAKE_CXX_COMPILER=g++ \
        -D CMAKE_MAKE_PROGRAM=make \
        -D USE_OPENMP=OFF \
        /opt/niftyreg && \
    make && \
    make install

# Download atlases
RUN mkdir /opt/atlases && \
    cd /tmp && \
    wget http://www.bic.mni.mcgill.ca/~vfonov/icbm/2009/mni_icbm152_nlin_sym_09a_nifti.zip && \
    ls && \
    unzip mni_icbm152_nlin_sym_09a_nifti.zip && \
    ls && \
    gzip mni_icbm152_nlin_sym_09a/mni_icbm152_t1_tal_nlin_sym_09a.nii  && \
    gzip mni_icbm152_nlin_sym_09a/mni_icbm152_t1_tal_nlin_sym_09a_face_mask.nii && \
    mv mni_icbm152_nlin_sym_09a/*.nii.gz /opt/atlases

# Clean non-required packages
RUN rm -r /opt/niftyreg && \
    apt-get -y  --allow-remove-essential remove \
        make \
        cmake \
        wget \
        zip \
        gzip \
        git \
    && \
    rm -rf /tmp/* /var/tmp/*

# Copy the required script to run the defacing

ADD run.sh /usr/local/bin
#ADD run_test.sh /usr/local/bin
RUN chmod 775 /usr/local/bin/run.sh
# /usr/local/bin/run_test.sh

ADD nifti_to_dicom.py /


LABEL org.nrg.commands="[{\"name\": \"AI4VBH-deface (based on NiftyReg)\", \"label\": \"AI4VBH-deface (based on NiftyReg)\", \"description\": \"Module to deface head image based on segmentation propagation and image smoothing.\", \"version\": \"1.0\", \"schema-version\": \"1.0\", \"info-url\": \"None\", \"image\": \"int-cme01.isd.kcl.ac.uk/xnat/ai4vbh_defacing:2.0\", \"type\": \"docker\", \"command-line\": \"run.sh /input\", \"mounts\": [{\"name\": \"dicom-in\", \"writable\": false, \"path\": \"/input\"}, {\"name\": \"output-mount\", \"writable\": true, \"path\": \"/output\"}], \"environment-variables\": {}, \"ports\": {}, \"inputs\": [], \"outputs\": [{\"name\": \"defaced-output\", \"description\": \"The input image has been defaced\", \"required\": true, \"mount\": \"output-mount\"}], \"xnat\": [{\"name\": \"AI4VBH-defacing\", \"label\": null, \"description\": \"Run the defacing processing from a Session\", \"contexts\": [\"xnat:imageScanData\"], \"external-inputs\": [{\"name\": \"scan\", \"label\": null, \"description\": \"Input scan\", \"type\": \"Scan\", \"matcher\": \"'DICOM' in @.resources[*].label\", \"required\": true, \"load-children\": true}], \"derived-inputs\": [{\"name\": \"scan-dicoms\", \"label\": null, \"description\": \"The dicom resource on the scan\", \"type\": \"Resource\", \"matcher\": \"@.label == 'DICOM'\", \"required\": true, \"provides-files-for-command-mount\": \"dicom-in\", \"load-children\": true, \"derived-from-wrapper-input\": \"scan\"}, {\"name\": \"input-scan-id\", \"label\": null, \"description\": \"The input scan's id\", \"type\": \"string\", \"required\": true, \"load-children\": true, \"derived-from-wrapper-input\": \"scan\", \"derived-from-xnat-object-property\": \"id\"}], \"output-handlers\": [{\"name\": \"defaced\", \"accepts-command-output\": \"defaced-output\", \"via-wrapup-command\": null, \"as-a-child-of\": \"input-scan\", \"type\": \"Resource\", \"label\": \"DEFACED_#input-scan-id#\", \"tags\": []}]}], \"reserve-memory\": 1000, \"limit-cpu\": 1, \"container-labels\": {}, \"generic-resources\": {}, \"ulimits\": {}}]"
