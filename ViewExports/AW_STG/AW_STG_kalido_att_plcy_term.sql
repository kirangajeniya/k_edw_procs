
CREATE VIEW kalido.att_plcy_term
AS

    SELECT  PolicyTermCode COLLATE DATABASE_DEFAULT AS be_cd ,
            PolicyTermName COLLATE DATABASE_DEFAULT AS be_name
    FROM    edw_staging.genius.POLICYTERM
    
	UNION
	
	--Dragon
	SELECT  PolicyTermCode COLLATE DATABASE_DEFAULT AS be_cd ,
            PolicyTermName COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.Dragon.PolicyTerm
	
	UNION
	
	--Premium SG  Chris M June 14, 2018
	SELECT  PolicyTermCode COLLATE DATABASE_DEFAULT AS be_cd ,
            PolicyTermName COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.premium_sg.PolicyTerm

-- Vladimir Savchuk 2022/09/28
  UNION
  SELECT
    PolicyTermCode COLLATE DATABASE_DEFAULT AS be_cd,
    PolicyTermName COLLATE DATABASE_DEFAULT AS be_name
  FROM
    EDW_Staging.openbox.PolicyTerm
	
	UNION 
	
	SELECT  PolicyTermCode COLLATE DATABASE_DEFAULT AS be_cd ,
            PolicyTermName COLLATE DATABASE_DEFAULT AS be_name
    FROM    EDW_Staging.premium_au.PolicyTerm

