
CREATE VIEW kalido.att_canc_term
AS

	SELECT CancellationTermsCode COLLATE DATABASE_DEFAULT AS be_cd,
           CancellationTermsName COLLATE DATABASE_DEFAULT AS be_name FROM edw_staging.genius.CANCELTERMS 
    

