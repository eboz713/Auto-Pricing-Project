DROP TABLE IF EXISTS model_data;

CREATE TABLE model_data AS
WITH sev AS (
  SELECT IDpol, COUNT(*) AS n_sev, SUM(ClaimAmount) AS total_claim
  FROM sev_raw GROUP BY IDpol)
SELECT f.IDpol,
       MIN(f.ClaimNb, 4)     AS ClaimNb,
       MIN(f.Exposure, 1.0)  AS Exposure,
       f.Area, f.VehPower, f.VehAge, f.DrivAge, f.BonusMalus,
       f.VehBrand, f.VehGas, f.Density, f.Region,
       COALESCE(s.n_sev, 0)       AS n_sev,
       COALESCE(s.total_claim, 0) AS total_claim
FROM freq_raw f
LEFT JOIN sev s ON f.IDpol = s.IDpol;