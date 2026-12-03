
CREATE VIEW cognos.stage_att_tirs_acct_doc_typ
AS
/*

SELECT * FROM      AW_STG.kalido.att_tirs_acct_doc_typ s
SELECT * FROM      AW_STG.cognos.stage_att_tirs_acct_doc_typ
SELECT hash_value, COUNT(*) FROM cognos.stage_att_tirs_acct_doc_typ GROUP BY hash_value HAVING COUNT(*) > 1 ORDER BY hash_value
SELECT * FROM      edw_preprod.dbo.att_tirs_acct_doc_typ s
SELECT * FROM      edw_preprod.cognos.att_tirs_acct_doc_typ

*/

 SELECT  ISNULL(be_id, ROW_NUMBER() OVER ( ORDER BY row_key )) AS be_id ,
					BE_CD, 
          BE_NAME,

          lower(convert(varchar(256),hashbytes('sha2_256',CONCAT_WS(char(7)
                                , isnull(be_name, char(2))
                                  , CAST(ISNULL(BE_CD, char(2)) AS VARCHAR(255))
														      ) ) ,2) ) AS hash_value
							FROM    ( SELECT    DISTINCT tt.be_id AS be_id,
									tt.TIRS_ACCT_DOC_TYP_CD AS row_key,
                  s.BE_CD
                , s.BE_NAME
						  FROM      AW_STG.kalido.att_tirs_acct_doc_typ s
									LEFT JOIN EDW_PREPROD.cognos.att_tirs_acct_doc_typ tt ON s.be_cd = tt.TIRS_ACCT_DOC_TYP_CD
									AND tt.end_date = '9999-12-31'                               
            ) source_data  
    

