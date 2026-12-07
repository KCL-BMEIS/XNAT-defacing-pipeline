## BMEIS XNAT Defacing Pipeline - July 2026:

Updated ai4vbh XNAT Defacing Pipeline.

Defaces Nifti files then converts back to DICOM files. Assumes original DICOM files exist.

This uses Niftyreg to deface: https://github.com/KCL-BMEIS/niftyreg

Output are scan-level resources NIFTI_DEFACED and DICOM_DEFACED

Limited testing done. The conversion back to DICOM requires testing before deployment.  

To build:

`docker build --build-arg now="$(date +%d-%m-%Y)" -t int-cme01.isd.kcl.ac.uk/xnat/ai4vbh_defacing_dicom:dev .`

**Possible issues with nifti_to_dicom.py:**

* Axis/orientation transposition: NIfTI stores voxels as (X, Y, Z) in RAS orientation. DICOM slices expect (rows, cols) = (Y, X), so you need .T when extracting each slab. If your results look flipped or rotated, you may additionally need np.flipud / np.fliplr depending on the scanner's coordinate system.



