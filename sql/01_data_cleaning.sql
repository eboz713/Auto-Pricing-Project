SELECT COUNT(*) AS rows, COUNT(DISTINCT IDpol) AS policies FROM freq_raw;


SELECT MIN(Exposure), MAX(Exposure), SUM(Exposure > 1) AS over_one_year FROM freq_raw;


SELECT ClaimNb, COUNT(*) AS policies, SUM(Exposure) AS exposure
FROM freq_raw GROUP BY ClaimNb ORDER BY ClaimNb;


SELECT COUNT(*) FROM sev_raw s
LEFT JOIN freq_raw f ON s.IDpol = f.IDpol
WHERE f.IDpol IS NULL;


WITH s AS (
  SELECT IDpol, COUNT(*) AS n_sev FROM sev_raw GROUP BY IDpol)
SELECT f.ClaimNb, COALESCE(s.n_sev, 0) AS n_sev, COUNT(*) AS policies
FROM freq_raw f LEFT JOIN s ON f.IDpol = s.IDpol
GROUP BY 1, 2 ORDER BY 1, 2;


SELECT COUNT(*) FROM sev_raw WHERE ClaimAmount < 100;
SELECT * FROM sev_raw ORDER BY ClaimAmount DESC LIMIT 10;