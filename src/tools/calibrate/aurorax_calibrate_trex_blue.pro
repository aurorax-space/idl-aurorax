; -------------------------------------------------------------
; Copyright 2024 University of Calgary
;
; Licensed under the Apache License, Version 2.0 (the "License");
; you may not use this file except in compliance with the License.
; You may obtain a copy of the License at
;
; http://www.apache.org/licenses/LICENSE-2.0
;
; Unless required by applicable law or agreed to in writing, software
; distributed under the License is distributed on an "AS IS" BASIS,
; WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
; See the License for the specific language governing permissions and
; limitations under the License.
; -------------------------------------------------------------

;+
; :Description:
;       Calibrate one or more TREx Blueline images by applying a number of calibrations,
;       such as dark frame subtraction, flatfield calibration, and calibration to
;       Rayleighs. Each calibration step can be omitted, if desired.

; :Parameters:
;       images: in, required, Array
;         array of images to calibrate
;
; :Keywords:
;       cal_flatfield: in, optional, Struct
;         the flatfield calibration to use (if desired), usually a result of reading a calibration file
;       cal_rayleighs: in, optional, Struct
;         the rayleighs calibration to use (if desired), usually a result of reading a calibration file
;       cal_dark_template: in, optional, Struct
;         the dark template calibration to use, usually a result of reading a calibration file. Required
;         unless the dark subtraction step is omitted
;       exposure_length_sec: in, optional, Float
;         the exposure length for the image data being calibrated (defaults to 2.98952)
;       no_dark_subtract: in, optional, Boolean
;         omits the dark subtraction step of the calibration process
;
; :Returns:
;       Array
;
; :Examples:
;       rayleighs_images = aurorax_calibrate_trex_blue(images, cal_flatfield=flatfield_cal, cal_rayleighs=rayleighs_cal, cal_dark_template=dark_template_cal)
;       bg_subtracted_images = aurorax_calibrate_trex_blue(images, cal_dark_template=dark_template_cal)
;+
function aurorax_calibrate_trex_blue, $
  images, $
  cal_flatfield = cal_flatfield, $
  cal_rayleighs = cal_rayleighs, $
  cal_dark_template = cal_dark_template, $
  exposure_length_sec = exposure_length_sec, $
  no_dark_subtract = no_dark_subtract
  ; Init
  calibrated_images = images

  ; Default exposure of 2.98952 seconds
  if not keyword_set(exposure_length_sec) then exposure_length_sec = 2.98952

  ; Skip dark frame subtraction if desired
  if keyword_set(no_dark_subtract) then goto, skip_dark_frame

  ; The dark template is needed for the dark frame subtraction
  if not keyword_set(cal_dark_template) then begin
    print, '[aurorax_calibrate_trex_blue] Error: cal_dark_template must be supplied to perform the dark frame subtraction step'
    return, !null
  endif

  ; Perform dark frame subtraction
  calibrated_images = __aurorax_perform_dark_template_calibration(calibrated_images, cal_dark_template, 16)
  skip_dark_frame:

  ; Skip flatfield calibration if desired
  if not keyword_set(cal_flatfield) then goto, skip_cal_flatfield

  ; Perform flatfield calibration
  calibrated_images = __aurorax_perform_flatfield_calibration(calibrated_images, cal_flatfield)
  skip_cal_flatfield:

  ; Skip rayleighs calibration if desired
  if not keyword_set(cal_rayleighs) then goto, skip_cal_rayleighs

  ; Perform rayleighs calibration
  calibrated_images = __aurorax_perform_rayleighs_calibration(calibrated_images, cal_rayleighs, exposure_length_sec)
  skip_cal_rayleighs:

  return, calibrated_images
end
