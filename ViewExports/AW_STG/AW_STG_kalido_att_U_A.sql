CREATE VIEW kalido.att_U_A
AS

    SELECT  UACode COLLATE DATABASE_DEFAULT AS be_cd ,
            UAName COLLATE DATABASE_DEFAULT AS be_name,
			FirstName COLLATE DATABASE_DEFAULT AS FirstName,
			LastName COLLATE DATABASE_DEFAULT AS LastName
    FROM    EDW_Staging.Genius.UA

	UNION

	/*Santosh - 27/06/2017 - Added below code to accomodate FGEN related Underwritting Assistance details*/
	SELECT  
			[u_a_code] COLLATE DATABASE_DEFAULT AS be_cd ,
            [u_a_name] COLLATE DATABASE_DEFAULT AS be_name,
			[u_a_first_name] COLLATE DATABASE_DEFAULT AS FirstName,
			[u_a_last_name] COLLATE DATABASE_DEFAULT AS LastName

    FROM    EDW_Staging.FGEN.U_A WITH (NOLOCK)

	UNION

	--websure
	SELECT  
			[u_a_code] COLLATE DATABASE_DEFAULT AS be_cd ,
            [u_a_name] COLLATE DATABASE_DEFAULT AS be_name,
			[u_a_first_name] COLLATE DATABASE_DEFAULT AS FirstName,
			[u_a_last_name] COLLATE DATABASE_DEFAULT AS LastName

    FROM    EDW_Staging.websure.U_A WITH (NOLOCK)

			UNION

	--Vault
	SELECT  
			[u_a_code] COLLATE DATABASE_DEFAULT AS be_cd ,
            [u_a_name] COLLATE DATABASE_DEFAULT AS be_name,
			[u_a_first_name] COLLATE DATABASE_DEFAULT AS FirstName,
			[u_a_last_name] COLLATE DATABASE_DEFAULT AS LastName

    FROM    EDW_Staging.VAULT.U_A WITH (NOLOCK)    

		UNION

	--premium sg
	SELECT  
			[u_a_code] COLLATE DATABASE_DEFAULT AS be_cd ,
            [u_a_name] COLLATE DATABASE_DEFAULT AS be_name,
			[u_a_first_name] COLLATE DATABASE_DEFAULT AS FirstName,
			[u_a_last_name] COLLATE DATABASE_DEFAULT AS LastName

    FROM    EDW_Staging.premium_sg.U_A WITH (NOLOCK)    

			UNION

	--premium hk
	SELECT  
			[u_a_code] COLLATE DATABASE_DEFAULT AS be_cd ,
            [u_a_name] COLLATE DATABASE_DEFAULT AS be_name,
			[u_a_first_name] COLLATE DATABASE_DEFAULT AS FirstName,
			[u_a_last_name] COLLATE DATABASE_DEFAULT AS LastName

    FROM    EDW_Staging.premium_hk.U_A WITH (NOLOCK)  

		UNION

	SELECT  
			[u_a_code] COLLATE DATABASE_DEFAULT AS be_cd ,
            [u_a_name] COLLATE DATABASE_DEFAULT AS be_name,
			[u_a_first_name] COLLATE DATABASE_DEFAULT AS FirstName,
			[u_a_last_name] COLLATE DATABASE_DEFAULT AS LastName

    FROM    EDW_Staging.premium_au.U_A WITH (NOLOCK)    

