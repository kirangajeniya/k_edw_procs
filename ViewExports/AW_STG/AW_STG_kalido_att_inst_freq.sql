CREATE VIEW kalido.att_inst_freq
AS

    SELECT  InstallmentFrequencyCode COLLATE DATABASE_DEFAULT AS be_cd ,
            InstallmentFrequencyName COLLATE DATABASE_DEFAULT AS be_name
    FROM    edw_staging.genius.INSTALLMENTFREQUENCY
    
	UNION ALL
	
	SELECT  InstallmentFrequencyCode COLLATE DATABASE_DEFAULT AS be_cd ,
            InstallmentFrequencyName COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.FGEN.InstallmentFrequency

	UNION ALL


	SELECT  InstallmentFrequencyCode COLLATE DATABASE_DEFAULT AS be_cd ,
            InstallmentFrequencyName COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.Vault.Vlt_InstallmentFrequency
	 
