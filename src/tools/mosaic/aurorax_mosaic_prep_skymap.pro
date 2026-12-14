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
;       Prepare skymaps to create a mosaic.
;
;       Takes skymap(s) and formats them in a way such that they
;       can be fed into the aurorax_mosaic_plot routine.
;
; :Parameters:
;       skymap_list: in, required, List
;         A list of skymap data objects, where each object is usually the return
;         value of aurorax_ucalgary_read(). Note that even if preparing a single
;         skymap object, it must be enclosed in a list.
;       altitude_km: in, required, Float
;         The altitude (in kilometers) at which the image data should be
;         prepared for mosaicing.
;
; :Returns:
;       Struct
;
; :Examples:
;       prepped_skymap = aurorax_prep_skymaps(list(aurorax_ucalgary_read(d.dataset, d.filenames)))
;+
function aurorax_mosaic_prep_skymap, skymap_list, altitude_km
  if typename(skymap_list) ne 'LIST' then begin
    print, '[aurorax_mosaic_prep_skymap] Error: Input skymaps must be stored in a list. Received type: ' + typename(skymap_list)
    return, !null
  endif
  if not isa(altitude_km, /scalar) then begin
    print, '[aurorax_mosaic_prep_skymap] Error: Altitude must be a scalar. Received type: ' + typename(altitude_km)
    return, !null
  endif

  elevation = list()
  polyfill_lat = list()
  polyfill_lon = list()
  site_uid = []
  for k = 0, n_elements(skymap_list) - 1 do begin
    skymap = skymap_list[k]
    
    if where(site_uid eq skymap.site_uid, /null) ne !null then begin
      if skymap.project_uid eq 'spect' then begin
        site_uid = [site_uid, skymap.site_uid+'_spect']
      endif else begin
        site_uid = [site_uid, skymap.site_uid+'_asi']
      endelse
    endif else begin
      site_uid = [site_uid, skymap.site_uid]
    endelse

    ; set image dimensions
    if n_elements(size(skymap.full_elevation, /dimensions)) eq 1 then begin
      ; spect data
      height = (size(skymap.full_elevation, /dimensions))[0]
      SPECT_WIDTH_DEG = 1.0
    endif else begin
      ; asi data
      width = (size(skymap.full_elevation, /dimensions))[0]
      height = (size(skymap.full_elevation, /dimensions))[1]
    endelse    

    ; grab necessary data from skymap
    altitudes = skymap.full_map_altitude
    lats = skymap.full_map_latitude
    lons = skymap.full_map_longitude
    lons[where(lons gt 180)] -= 360
    elev = skymap.full_elevation
        
    ; We need to handle spectrograph and ASI skymaps differently due
    ; to the sizes. It is easiest to just seperate the logic.
    if skymap.project_uid eq 'spect' then begin
      ; create this site's filling arrays
      site_polyfill_lon = dblarr(5, height)
      site_polyfill_lat = dblarr(5, height)
      
      ; convert altitudes to km for interpolation
      interp_alts = altitudes / 1000.

      ; grab lats and lons of each spatial bin at the desired altitude
      if where(float(altitude_km) eq interp_alts, /null) ne !null then begin
        ; no interpolation required
        alt_idx = (where(float(altitude_km) eq interp_alts, /null))[0]
        bin_lats = double(reform(lats[*, alt_idx]))
        bin_lons = double(reform(lons[*, alt_idx]))
      endif else begin
        ; interpolation is required (extrapolates if outside of the skymap altitudes)
        bin_lats = dblarr(height)
        bin_lons = dblarr(height)
        for i = 0, height - 1 do begin
          bin_lats[i] = interpol(lats[i, *], interp_alts, altitude_km)
          bin_lons[i] = interpol(lons[i, *], interp_alts, altitude_km)
        endfor
      endelse

      ; skymap lats and lons are the centers of the spatial bins, so the edges
      ; of each bin are taken as halfway to the neighbouring bins
      edge_lats = replicate(!values.d_nan, height + 1)
      edge_lons = replicate(!values.d_nan, height + 1)
      edge_lats[1 : height - 1] = (bin_lats[0 : height - 2] + bin_lats[1 : height - 1]) / 2.0
      edge_lons[1 : height - 1] = (bin_lons[0 : height - 2] + bin_lons[1 : height - 1]) / 2.0

      ; iterate through each image pixel
      for i = 0, height - 1 do begin
        if ~finite(elev[i]) then continue

        lat1 = edge_lats[i]
        lat2 = edge_lats[i + 1]
        lon1 = edge_lons[i]
        lon2 = edge_lons[i + 1]

        ; bins at the ends of the field of view only have one neighbour, so
        ; the other edge is taken as the same distance from the bin center
        if ~finite(lat1) then begin
          lat1 = 2.0 * bin_lats[i] - lat2
          lon1 = 2.0 * bin_lons[i] - lon2
        endif else if ~finite(lat2) then begin
          lat2 = 2.0 * bin_lats[i] - lat1
          lon2 = 2.0 * bin_lons[i] - lon1
        endif

        ; get estimates of pixel corners based on spectrograph width in degrees
        pix_lons = [lon1 - SPECT_WIDTH_DEG / 2.0, lon2 - SPECT_WIDTH_DEG / 2.0, lon2 + SPECT_WIDTH_DEG / 2.0, lon1 + SPECT_WIDTH_DEG / 2.0, lon1 - SPECT_WIDTH_DEG / 2.0]
        pix_lats = [lat1, lat2, lat2, lat1, lat1]

        ; Skip any nans, as we only fill pixels with 4 finite corners
        if where(~finite(pix_lons), /null) ne !null then continue
        if where(~finite(pix_lats), /null) ne !null then continue

        ; Insert into master arrays
        site_polyfill_lon[*, i] = pix_lons
        site_polyfill_lat[*, i] = pix_lats
      endfor
      
      ; Flatten this site's filling and elevation arrays and insert them into master arrays
      site_polyfill_lon = reform(site_polyfill_lon, 5, height)
      site_polyfill_lat = reform(site_polyfill_lat, 5, height)
      elev = reform(elev, height)
      
    endif else begin
      ; create this site's filling arrays
      site_polyfill_lon = dblarr(5, width, height)
      site_polyfill_lat = dblarr(5, width, height)
      
      ; convert altitudes to km for interpolation
      interp_alts = altitudes / 1000.

      ; iterate through each image pixel
      for i = 0, width - 1 do begin
        for j = 0, height - 1 do begin
          if ~finite(elev[i, j]) then continue

          if where(float(altitude_km) eq interp_alts, /null) ne !null then begin
            ; no interpolation required
            alt_idx = where(float(altitude_km) eq interp_alts, /null)

            ; grab longitudes of pixel corners at desired altitudes
            lon1 = lons[i, j, alt_idx]
            lon2 = lons[i + 1, j, alt_idx]
            lon3 = lons[i + 1, j + 1, alt_idx]
            lon4 = lons[i, j + 1, alt_idx]
            pix_lons = [lon1, lon2, lon3, lon4, lon1]

            ; Skip any nans, as we only fill pixels with 4 finite corners
            if where(~finite(pix_lons), /null) ne !null then continue

            ; repeat above for latitudes
            lat1 = lats[i, j, alt_idx]
            lat2 = lats[i + 1, j, alt_idx]
            lat3 = lats[i + 1, j + 1, alt_idx]
            lat4 = lats[i, j + 1, alt_idx]
            pix_lats = [lat1, lat2, lat3, lat4, lat1]

            ; Skip any nans, as we only fill pixels with 4 finite corners
            if where(~finite(pix_lons), /null) ne !null then continue

            ; Insert into master arrays
            site_polyfill_lon[*, i, j] = pix_lons
            site_polyfill_lat[*, i, j] = pix_lats
          endif else begin
            ; interpolation is required (extrapolates if outside of the skymap altitudes)
            ; interpolate longitudes of pixel corners at desired altitudes
            lon1 = interpol(lons[i, j, *], interp_alts, altitude_km)
            lon2 = interpol(lons[i + 1, j, *], interp_alts, altitude_km)
            lon3 = interpol(lons[i + 1, j + 1, *], interp_alts, altitude_km)
            lon4 = interpol(lons[i, j + 1, *], interp_alts, altitude_km)
            pix_lons = [lon1, lon2, lon3, lon4, lon1]

            ; Skip any nans, as we only fill pixels with 4 finite corners
            if where(~finite(pix_lons), /null) ne !null then continue
            ; repeat above for latitudes
            lat1 = interpol(lats[i, j, *], interp_alts, altitude_km)
            lat2 = interpol(lats[i + 1, j, *], interp_alts, altitude_km)
            lat3 = interpol(lats[i + 1, j + 1, *], interp_alts, altitude_km)
            lat4 = interpol(lats[i, j + 1, *], interp_alts, altitude_km)
            pix_lats = [lat1, lat2, lat3, lat4, lat1]

            ; Skip any nans, as we only fill pixels with 4 finite corners
            if where(~finite(pix_lons), /null) ne !null then continue

            ; Insert into master arrays
            site_polyfill_lon[*, i, j] = pix_lons
            site_polyfill_lat[*, i, j] = pix_lats
          endelse
        endfor
      endfor

      ; Flatten this site's filling and elevation arrays and insert them into master arrays
      site_polyfill_lon = reform(site_polyfill_lon, 5, width * height)
      site_polyfill_lat = reform(site_polyfill_lat, 5, width * height)
      elev = reform(elev, (width * height))
    endelse
    
    ; Add to master lists
    polyfill_lon.add, site_polyfill_lon
    polyfill_lat.add, site_polyfill_lat
    elevation.add, elev
  endfor
  
  ; cast into skymap_data struct
  prepped_skymaps = hash('polyfill_lat', polyfill_lat, 'polyfill_lon', polyfill_lon, 'elevation', elevation, 'site_uid', site_uid)

  return, prepped_skymaps
end
