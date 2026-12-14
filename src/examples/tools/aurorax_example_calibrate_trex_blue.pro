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

pro aurorax_example_calibrate_trex_blue
  ; -------------------------
  ; Calibrating TREx Blueline
  ; -------------------------
  ;
  ; When working with narrow band image data such as TREx Blueline and you'd like to convert the image to physical
  ; units (Rayleighs), there are various corrections and calibrations that need to be done. We as data
  ; providers, make available calibration files for each camera that help with this process. For
  ; TREx Blueline, files can be found at the below data tree, or you can use the tooling to download them.
  ;
  ;   https://data.phys.ucalgary.ca/sort_by_project/TREx/blueline/calibration/
  ;
  ; For a complete overview of how to determine which calibration files should be used, refer to the
  ; crib sheet:
  ;                 aurorax_ucalgary_example_calibrations.pro
  ;
  ; There are three corrections and calibrations to do, where the order is important:
  ;
  ;   1. Dark frame correction
  ;   2. Flatfield correction
  ;   3. Radiometric calibration
  ;
  
  ; First, download and read some TREx Blueline data
  d = aurorax_ucalgary_download('TREX_BLUE_RAW', '2023-02-23T11:45:00', '2023-02-23T11:55:00', site_uid = 'rabb')
  image_data = aurorax_ucalgary_read(d.dataset, d.filenames)

  ; Download and read flatfield calibration files. We search for any calibration files
  ; in the years leading up to the date of interest and then use the most recent.
  ;
  ; When it comes to calibrations for narrow-band imagers, the device unique identifier is used to get
  ; the correct calibration and correction files. This number is a unique ID for the detector used at
  ; that site, and they can move around different sites over the years of operating the instruments
  ; (primarily driven by repairs to the detectors).
  ;
  ; The device UID is contained in the filenames and in the metadata.
  dataset_name = 'TREX_BLUE_CALIBRATION_FLATFIELD_IDLSAV'
  start_search_ts = '2010-02-23T11:00:00'
  device_uid = '815'
  d = aurorax_ucalgary_download(dataset_name, start_search_ts, '2023-02-23T11:00:00', device_uid = device_uid)
  flatfield_cal = (aurorax_ucalgary_read(d.dataset, d.filenames))[-1].data[0]

  ; Repeat the above process for Rayleighs calibration
  dataset_name = 'TREX_BLUE_CALIBRATION_RAYLEIGHS_IDLSAV'
  start_search_ts = '2010-02-23T11:00:00'
  device_uid = '815'
  d = aurorax_ucalgary_download(dataset_name, start_search_ts, '2023-02-23T11:00:00', device_uid = device_uid)
  rayleighs_cal = (aurorax_ucalgary_read(d.dataset, d.filenames))[-1].data[0]

  ; Repeat the above process for the dark template, which is used for the dark frame subtraction
  dataset_name = 'TREX_BLUE_CALIBRATION_DARKTEMPLATE_IDLSAV'
  start_search_ts = '2010-02-23T11:00:00'
  device_uid = '815'
  d = aurorax_ucalgary_download(dataset_name, start_search_ts, '2023-02-23T11:00:00', device_uid = device_uid)
  dark_template_cal = (aurorax_ucalgary_read(d.dataset, d.filenames))[-1].data[0]

  ; Calibrate the image data - note that dark frame is subtracted automatically unless /no_dark_subtract is passed
  images = image_data.data
  calibrated_images = aurorax_calibrate_trex_blue( $
    images, $
    cal_flatfield = flatfield_cal, $
    cal_rayleighs = rayleighs_cal, $
    cal_dark_template = dark_template_cal)

  ; Plot before and after calibration
  raw_im = image(images[*, *, 80], title = 'Raw Image', location = [5, 5], rgb_table = 1, dimensions = [400, 400])
  cal_im = image(calibrated_images[*, *, 80], title = 'Calibrated Image (Rayleighs)', location = [517, 5], rgb_table = 1, dimensions = [400, 400])
end
