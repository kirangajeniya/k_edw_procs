





/*********************************************************************************************** 
VIEW   NAME        :	ri_risks_resume_sub_view
MIGRATED BY        :    EXODUS TOOL
MIGRATED ON        : 	23-12-2005
**********************************************************************************************/
CREATE VIEW [dbo].[ri_risks_resume_sub_view]

AS 
SELECT 	r3a.r3_n_omr, 
		SUM(ISNULL(r3a.r3_a_val1, 0)/r3a.r3_p_roe) AS total_prem 
FROM 	dbo. r3_3_values r3a 
WHERE 	r3a.r3_c_val = '54' AND 
		ISNULL(r3a.r3_c_ccy, '') <> '' AND 
		r3a.r3_p_roe > 0 
		GROUP BY 	r3a.r3_n_omr








