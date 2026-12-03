



/*********************************************************************************************** 
VIEW   NAME        :	ri_risks_resume_sub2_view
MIGRATED BY        :    EXODUS TOOL
MIGRATED ON        : 	16-11-2005
**********************************************************************************************/
CREATE VIEW [dbo].[ri_risks_resume_sub2_view]
AS 
	SELECT  r3_n_omr, 
			SUM(((ISNULL(r3_a_val1,0))/100) * CAST ( r3_c_val1 AS INT)) AS ricost 
	FROM 	dbo.r3_3_values 
	WHERE 	r3_c_val='06' 
	GROUP BY r3_n_omr
















