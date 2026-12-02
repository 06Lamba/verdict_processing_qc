# SOP: VERDICT bladder ROI QA check

Dec 2, 2026 · @Ali

## Purpose and pass criteria

A VERDICT fit passes this check when, in an ROI drawn inside the bladder, the median fIC is below 0.1 and the median fEES is above 0.9. Urine in the bladder should look almost entirely like free water to the model, so intracellular signal should be close to zero and extracellular–extravascular signal close to one.

Run the check separately for each fit in the VERDICT\_RESULTS folder.

| Map | Pass condition | Fits it applies to |
| --- | --- | --- |
| fIC | median < 0.1 | classic\_tikhonov, fast\_lsq |
| fEES | median > 0.9 | classic\_tikhonov, fast\_lsq |
| fVASC | Not assessed (shown for reference only) | classic\_tikhonov |

Both conditions must be met for a fit to pass. All maps are clipped to 0–1 before the medians are calculated.

## Requirements

You need MATLAB R2022b or later with the Medical Imaging Toolbox, and these four files together in one folder on the MATLAB path:

| File | What it does |
| --- | --- |
| `verdict_classic_tikhonov_roi.m` | Runs the check for the classic Tikhonov fit (fIC, fEES, fVASC) |
| `verdict_fast_lsq_roi.m` | Runs the check for the fast least-squares fit (fIC, fEES) |
| `loadVerdictMaps.m` | Loads the maps, clips them to 0–1 and checks they line up (called by the scripts) |
| `viewVerdictMapsROI.m` | The viewer: side-by-side axial maps, ROI drawing and medians (called by the scripts) |

The VERDICT\_RESULTS folder must contain a subfolder for each fit, each with a `DICOM` folder and an `outputs.mat` file:

```
VERDICT_RESULTS/
    classic_tikhonov/
        DICOM/        (contains fICx1000_Classic_Tikonhov_*.dcm)
        outputs.mat   (contains fIC, fEES, fVASC)
    fast_lsq/
        DICOM/        (contains fICx1000_Short_LSq_*.dcm)
        outputs.mat   (contains fIC, fEES)
```

## Before you start: download the results from XNAT

Download the Resources folder for the scan before running any MATLAB script.

1. In XNAT, open the session you want to check.
2. Open the **Manage Files** tab for that session.
3. Download the **Resources** folder to your computer, and unzip it if it downloads as a .zip file.
4. Find the **VERDICT\_RESULTS** folder inside the Resources folder. This is the folder you will select in step 2 of the procedure.
5. Check that VERDICT\_RESULTS contains the fit folders shown under Requirements (classic\_tikhonov and/or fast\_lsq, each with a DICOM folder and outputs.mat).

## Procedure

Repeat these steps for each fit: run `verdict_classic_tikhonov_roi.m` for classic Tikhonov and `verdict_fast_lsq_roi.m` for fast LSq.

1. **Start the script.** Open the script for the fit in MATLAB and press Run.
2. **Choose the folder.** When the folder dialog opens, select the VERDICT\_RESULTS folder inside the Resources folder you downloaded from XNAT. Select VERDICT\_RESULTS itself, not the Resources folder or a fit folder.
3. **Check the load summary.** In the Command Window, confirm that:
   - the slice count and volume size are as expected for the scan (for example 14 slices of 176 × 176 for classic Tikhonov, or 20 slices of 224 × 224 for fast LSq);
   - "Alignment check" reads 100.0% (or at least 99%). If the script stops with an alignment error, do not continue: see Troubleshooting.
4. **Find the bladder.** In the viewer window, use the Slice slider to move through the axial slices. Choose the slice where the bladder is largest. The bladder should appear dark on fIC and bright on fEES.
5. **Choose the ROI shape.** Pick Polygon, Freehand, Circle or Square from the menu. Polygon or Freehand fit an irregular bladder best; Circle or Square are quicker for a large, round bladder.
6. **Draw the ROI on the fIC image** (the left-hand map):
   - Polygon: click round the region, then double-click (or click the first point) to close it.
   - Freehand: click and drag round the region.
   - Circle: click and drag out from the centre.
   - Square: click and drag from one corner.
7. **Keep the ROI well inside the bladder.** Stay a few voxels in from the bladder wall on every side to avoid partial-volume effects. Avoid any visible artefact, catheter or debris. If needed, drag the ROI or its corners on any map; the copies on the other maps follow.
8. **Check the ROI on every map.** Confirm the copied ROI sits inside the bladder on fEES (and fVASC) as well as fIC.
9. **Read the medians.** The median for each map is shown above its image. The line along the bottom of the window, also printed in the Command Window, gives the fit name, slice number, number of ROI voxels and all medians.
10. **Record the results** as described in the next section.

## Recording the result

A fit passes only if the fIC median is below 0.1 **and** the fEES median is above 0.9 in the same ROI. Record one row per fit in the `aspire_optional_component_checklist.xlxs` spread sheet, copying the values from the summary line at the bottom of the viewer.

| Fit | Slice | ROI voxels | fIC median | fEES median | Result |
| --- | --- | --- | --- | --- | --- |
| Classic VERDICT |  |  |  |  |  |
| Fast VERDICT |  |  |  |  |  |

If a fit fails, first check that the ROI is fully inside the bladder on every map and try the slice where the bladder is largest. If it still fails, record it as Fail and keep a screenshot of the viewer window. The latest results can also be read in MATLAB with `get(gcf, 'UserData')` while the viewer window is selected.

## Troubleshooting

| Message or symptom | Cause | What to do |
| --- | --- | --- |
| "No folder selected, so nothing was loaded." | The folder dialog was cancelled. | Run the script again and select a folder. |
| "There is no classic\_tikhonov (or fast\_lsq) folder in …" | The wrong folder was selected, often the fit folder itself. | Run again and select the VERDICT\_RESULTS folder that contains the fit folders. |
| "No files matching fICx1000\_… in …" | The DICOM folder has no fIC files with the expected names. | Check the fit was exported in full and the file names have not changed. |
| "Could not line up outputs.mat with the DICOM fIC" | outputs.mat and the DICOMs are not from the same fit run. | Stop. Do not record a result. Re-export the fit so both come from the same run. |
| "Undefined function 'loadVerdictMaps'" (or 'viewVerdictMapsROI') | The helper files are not on the MATLAB path. | Keep all four .m files in the same folder and run the script from there. |
| Edits to a script do not take effect | MATLAB is using an older copy open in the editor. | Close the file in the editor without saving, then reopen it. |
| The ROI disappears after pressing Draw ROI | Drawing was cancelled with Esc, or the shape was too small. | Press Draw ROI again and draw a larger shape. |
| The anatomy looks upside down or mirrored | Display orientation differs from your usual viewer. | The medians are not affected. Report it so the display in `viewVerdictMapsROI.m` can be corrected. |
