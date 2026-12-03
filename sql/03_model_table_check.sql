SELECT COUNT(*) AS policies, SUM(Exposure) AS total_exposure,
       SUM(ClaimNb) AS claims,
       SUM(ClaimNb) / SUM(Exposure) AS overall_frequency
FROM model_data;