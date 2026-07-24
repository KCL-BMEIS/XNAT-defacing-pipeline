#!/bin/bash


die(){
    echo >&2 "$@"
    exit 1
}


IN_DIR="/input/input_nii"
OUT_DIR="/output/output_nii"
#mkdir nifti
#dcm2niix -b y -6 -z y -m y -o /output /input
#dcm2niix -o /nifti $IN_DIR

echo "####### XNAT container for defacing of medical images. Based on NiftyReg only #########"
echo "####### build: $build_date"


shift

IN_FILE=$(ls ${IN_DIR}/*.nii* | head -1)
[[ -f ${IN_FILE} ]] || die "Did not find nii file in ${IN_DIR}"

echo IN_FILE=${IN_FILE}

PID=$$

ATLAS_IMAGE=/opt/atlases/mni_icbm152_t1_tal_nlin_sym_09a.nii.gz
ATLAS_MASK=/opt/atlases/mni_icbm152_t1_tal_nlin_sym_09a_face_mask.nii.gz
echo ATLAS_IMAGE=${ATLAS_IMAGE}
echo ATLAS_MASK=${ATLAS_MASK}

reg_aladin -ref ${IN_FILE} \
           -flo ${ATLAS_IMAGE}\
           -aff /tmp/${PID}_mat.txt \
           -lp 2 || die "Registration failed"
reg_resample -ref ${IN_FILE} \
             -flo ${ATLAS_MASK} \
             -trans /tmp/${PID}_mat.txt \
             -inter 0 \
             -res /tmp/${PID}_mask.nii.gz || die "Propagation failed"
reg_tools -in ${IN_FILE} \
          -float \
          -out /tmp/${PID}_input_float.nii.gz  || die "Input conversion failed"
reg_tools -in /tmp/${PID}_input_float.nii.gz \
          -smoG 5 5 5 \
          -out /tmp/${PID}_smoothed.nii.gz || die "Input smoothing failed"
reg_tools -in /tmp/${PID}_smoothed.nii.gz \
          -mul /tmp/${PID}_mask.nii.gz \
          -out /tmp/${PID}_out.nii.gz || die "Face masking failed"
reg_tools -in /tmp/${PID}_mask.nii.gz \
          -mul -1 \
          -out /tmp/${PID}_invert.nii.gz || die "Invert mask part 1 failed"
reg_tools -in /tmp/${PID}_invert.nii.gz \
          -add 1 \
          -out /tmp/${PID}_invert.nii.gz || die "Invert mask part 2 failed"
reg_tools -in ${IN_FILE} \
          -mul /tmp/${PID}_invert.nii.gz \
          -out /tmp/${PID}_smoothed.nii.gz || die "Face extraction failed"
reg_tools -in /tmp/${PID}_out.nii.gz \
          -add /tmp/${PID}_smoothed.nii.gz \
          -out ${OUT_DIR}/${PID}_out.nii.gz || die "Face composition failed"
cd /
echo "#### Running Nifti to DICOM"
python3 nifti_to_dicom.py