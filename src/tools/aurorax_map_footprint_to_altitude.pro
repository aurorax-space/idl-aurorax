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

function __aurorax_latlon_to_unit_vectors, lats, lons
  lat_rad = lats * !dpi / 180.0d
  lon_rad = lons * !dpi / 180.0d
  return, transpose([[cos(lat_rad) * cos(lon_rad)], [cos(lat_rad) * sin(lon_rad)], [sin(lat_rad)]])
end

;+
; :Description:
;   Map magnetic field-line footprints from one altitude to another, along the field line.
;
;   The B-trace footprints from the AuroraX search engine are at 100 km, while ASI data
;   is mapped at an assumed emission altitude. Field lines are not vertical, so a footprint
;   at 100 km will be offset from the same field line at the altitude of the image data.
;   This is a few km for data mapped at 110 km, and tens of km for redline data mapped at
;   230 km. AACGM is used to perform the calculations.
;
;   Note that the input and output coordinates are geodetic. Footprints from the AuroraX
;   search engine are geocentric, so use aurorax_geocentric_to_geodetic() on them first.
;
; :Arguments:
;   lats: in, required, Float or Array
;     geodetic latitude(s) of the footprints
;   lons: in, required, Float or Array
;     geodetic longitude(s) of the footprints, same number of elements as lats
;   from_altitude_km: in, required, Float
;     altitude of the input footprints, in km (use 100.0 for footprints from the
;     AuroraX search engine)
;   to_altitude_km: in, required, Float
;     altitude to map the footprints to, in km (normally the altitude that the image
;     data is mapped at)
;
; :Keywords:
;   aacgm_date: in, optional, String
;     a date string in the format 'YYYY-MM-DD' specifying the date to use for AACGM
;     coordinate transformations
;
; :Returns:
;   Struct with the tags lats and lons, the geodetic values at the new altitude as
;   double arrays, or !null if the inputs are invalid
;
; :Examples:
;   geod = aurorax_geocentric_to_geodetic(footprint_lats, footprint_lons)
;   mapped = aurorax_map_footprint_to_altitude(geod.lats, geod.lons, 100.0, 230.0, aacgm_date = '2023-02-24')
;   plots, mapped.lons, mapped.lats
;-
function aurorax_map_footprint_to_altitude, lats, lons, from_altitude_km, to_altitude_km, aacgm_date = aacgm_date
  ; check inputs
  in_lats = double(lats)
  in_lons = double(lons)
  if n_elements(in_lats) ne n_elements(in_lons) then begin
    print, '[aurorax_map_footprint_to_altitude] Error: lats and lons must have the same number of elements.'
    return, !null
  endif
  if (from_altitude_km lt 0) or (from_altitude_km gt 2000) or (to_altitude_km lt 0) or (to_altitude_km gt 2000) then begin
    print, '[aurorax_map_footprint_to_altitude] Error: altitudes must be between 0 and 2000 km.'
    return, !null
  endif

  ; If date is supplied for magnetic transformations, check correct format
  if keyword_set(aacgm_date) then begin
    if ~isa(aacgm_date, /string, /scalar) then begin
      print, '[aurorax_map_footprint_to_altitude] Error: keyword ''aacgm_date'' should be a scalar string in the format "YYYY-MM-DD"'
      return, !null
    endif
    if (strlen(aacgm_date) ne 10) or (strmid(aacgm_date, 4, 1) ne '-') or (strmid(aacgm_date, 7, 1) ne '-') then begin
      print, '[aurorax_map_footprint_to_altitude] Error: keyword ''aacgm_date'' should be a scalar string in the format "YYYY-MM-DD"'
      return, !null
    endif
  endif

  ; Set AACGM date variable
  if keyword_set(aacgm_date) then begin
    aacgm_yy = fix(strmid(aacgm_date, 0, 4))
    aacgm_mm = fix(strmid(aacgm_date, 5, 2))
    aacgm_dd = fix(strmid(aacgm_date, 8, 2))
    !null = aacgm_v2_setdatetime(aacgm_yy, aacgm_mm, aacgm_dd)
  endif else begin
    !null = aacgm_v2_setnow()
  endelse

  ; init output, we only work on the points that are real numbers
  mapped_lats = replicate(!values.d_nan, n_elements(in_lats))
  mapped_lons = replicate(!values.d_nan, n_elements(in_lats))
  good_idx = where(finite(in_lats) and finite(in_lons), n_good)
  if n_good eq 0 then return, {lats: mapped_lats, lons: mapped_lons}
  good_lats = in_lats[good_idx]
  good_lons = in_lons[good_idx]

  ; convert to magnetic coords, which are constant along a field line
  from_alts = replicate(double(from_altitude_km), n_good)
  to_alts = replicate(double(to_altitude_km), n_good)
  mag_pos = cnvcoord_v2(transpose([[good_lats], [good_lons], [from_alts]]), verbose = -1)
  mag_lats = reform(mag_pos[0, *])
  mag_lons = reform(mag_pos[1, *])

  ; convert back to geographic coords at both altitudes
  ;
  ; NOTE: AACGM does not invert exactly, converting there and back at a single altitude
  ; can land a few km from the starting point. So, we apply the difference between the two
  ; altitudes to the input points, instead of using the converted points directly.
  from_pos = cnvcoord_v2(transpose([[mag_lats], [mag_lons], [from_alts]]), /geo, verbose = -1)
  to_pos = cnvcoord_v2(transpose([[mag_lats], [mag_lons], [to_alts]]), /geo, verbose = -1)

  ; apply the difference, using unit vectors so the poles and +/-180 longitude are handled
  vectors = __aurorax_latlon_to_unit_vectors(good_lats, good_lons) + $
    __aurorax_latlon_to_unit_vectors(reform(to_pos[0, *]), reform(to_pos[1, *])) - $
    __aurorax_latlon_to_unit_vectors(reform(from_pos[0, *]), reform(from_pos[1, *]))
  mapped_lats[good_idx] = atan(reform(vectors[2, *]), sqrt(reform(vectors[0, *]) ^ 2 + reform(vectors[1, *]) ^ 2)) * 180.0d / !dpi
  mapped_lons[good_idx] = atan(reform(vectors[1, *]), reform(vectors[0, *])) * 180.0d / !dpi

  return, {lats: mapped_lats, lons: mapped_lons}
end
