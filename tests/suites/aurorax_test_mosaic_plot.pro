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
;
; Tests for how aurorax_mosaic_plot() handles missing data, using small made up
; images and skymaps. Mosaics are plotted to the Z-buffer, so no window is opened.

;+
; Plot sites on top of each other, each one a row of four pixels with the values
; in frames, and return the plotted value of those pixels (-1 is nothing plotted).
;-
function __atest_mosaic_plot_pixels, n_channels, frames, data_types
  compile_opt idl2

  sites = (['atha', 'gill', 'rabb'])[0 : n_elements(frames) - 1]
  images = hash()
  dimensions = hash()
  polyfill_lat = list()
  polyfill_lon = list()
  elevation = list()
  foreach site, sites, i do begin
    if (data_types[i] eq 'spect') then begin
      images[site] = [[frames[i]], [50.0, 50.0, 50.0, 50.0]]
      dimensions[site] = [4]
    endif else begin
      image = fltarr(n_channels, 2, 2, 2) + 50.0
      for channel = 0, n_channels - 1 do image[channel, *, *, 0] = reform(frames[i], 2, 2)
      images[site] = reform(image)
      dimensions[site] = [2, 2]
    endelse
    polyfill_lat.add, rebin([50.0, 60.0, 60.0, 50.0, 50.0], 5, 4)
    polyfill_lon.add, rebin([-108.0, -108.0, -104.0, -104.0, -108.0], 5, 4) + rebin(reform(4.0 * findgen(4), 1, 4), 5, 4)
    elevation.add, replicate(10.2, 4)
  endforeach
  prepped_data = hash('site_uid', sites, 'timestamps', ['2024-05-11 05:15:00', '2024-05-11 05:15:03'], 'images', images, $
    'images_dimensions', dimensions, 'data_types', data_types)
  prepped_skymap = hash('site_uid', sites, 'polyfill_lat', polyfill_lat, 'polyfill_lon', polyfill_lon, 'elevation', elevation)

  ; plot on a blue background
  original_device = !d.name
  set_plot, 'z'
  device, set_resolution = [400, 300], set_pixel_depth = 24, decomposed = 1
  erase, color = 'ff0000'x
  map_set, 55, -100, /mercator, limit = [45, -115, 65, -85], /noborder, /noerase
  aurorax_mosaic_plot, prepped_data, prepped_skymap, '2024-05-11T05:15:00', intensity_scales = [0, 255], spect_intensity_scales = [0, 255]
  plotted = tvrd(true = 1)

  ; read back the middle of each pixel
  values = intarr(4)
  for i = 0, 3 do begin
    xy = round(convert_coord(-106.0 + 4.0 * i, 55.0, /data, /to_device))
    rgb = fix(plotted[*, xy[0], xy[1]])
    values[i] = array_equal(rgb, [0, 0, 255]) ? -1 : rgb[0]
  endfor
  set_plot, original_device
  return, values
end

pro aurorax_test_mosaic_plot
  compile_opt idl2

  data = [100.0, 150.0, 200.0, 250.0]
  no_data = replicate(!values.f_nan, 4)
  partial_data = [100.0, 150.0, !values.f_nan, !values.f_nan]

  ; -----------------------------------------------------------
  atest_suite, 'mosaic plot -- sites with no data for a timestamp'
  ; -----------------------------------------------------------
  foreach n_channels, [1, 3] do begin
    desc = ' (' + strtrim(n_channels, 2) + ' channel)'
    atest_equal, __atest_mosaic_plot_pixels(n_channels, list(data), ['asi']), fix(data), 'a site with data is plotted' + desc
    atest_equal, __atest_mosaic_plot_pixels(n_channels, list(data, no_data), ['asi', 'asi']), fix(data), 'a site with no data is not plotted over another site' + desc
    atest_equal, __atest_mosaic_plot_pixels(n_channels, list(no_data, data), ['asi', 'asi']), fix(data), 'a site listed after one with no data is plotted' + desc
    atest_equal, __atest_mosaic_plot_pixels(n_channels, list(partial_data), ['asi']), [100, 150, -1, -1], 'nan pixels are not plotted' + desc
  endforeach

  ; -----------------------------------------------------------
  atest_suite, 'mosaic plot -- spectrograph and imager data with missing frames'
  ; -----------------------------------------------------------
  atest_equal, __atest_mosaic_plot_pixels(3, list(data, no_data), ['asi', 'spect']), fix(data), 'a spectrograph with no data is not plotted'
  atest_equal, __atest_mosaic_plot_pixels(3, list(no_data, data, partial_data), ['asi', 'asi', 'spect']), fix(data), 'imager and spectrograph data are plotted after a site with no data'
end
