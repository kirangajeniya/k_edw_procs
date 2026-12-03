
CREATE VIEW kalido.att_nbr_of_inst
AS

    SELECT  NumInstallmentsCode COLLATE DATABASE_DEFAULT AS be_cd ,
            CASE WHEN NumInstallmentsName IS NULL THEN NumInstallmentsCode + ' Installments' ELSE NumInstallmentsName END COLLATE DATABASE_DEFAULT AS be_name
    FROM    edw_staging.genius.NUMINSTALLMENTS
	
	UNION

	--Premium SG and Labuan data - Chris M June 15, 2018
	
    SELECT  NumInstallmentsCode COLLATE DATABASE_DEFAULT AS be_cd ,
            CASE WHEN NumInstallmentsName IS NULL THEN NumInstallmentsCode + ' Installments' ELSE NumInstallmentsName END COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.premium_sg.NumberOfInstallments	

	UNION 
		
    SELECT  NumInstallmentsCode COLLATE DATABASE_DEFAULT AS be_cd ,
            CASE WHEN NumInstallmentsName IS NULL THEN NumInstallmentsCode + ' Installments' ELSE NumInstallmentsName END COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.premium_au.NumberOfInstallments	


	; 
      

