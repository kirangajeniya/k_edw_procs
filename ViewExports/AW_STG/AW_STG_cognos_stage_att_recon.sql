
CREATE VIEW cognos.stage_att_recon
AS
/*

SELECT * FROM      AW_STG.kalido.att_recon s
SELECT * FROM      AW_STG.cognos.stage_att_recon
SELECT hash_value, COUNT(*) FROM cognos.stage_att_recon GROUP BY hash_value HAVING COUNT(*) > 1 ORDER BY hash_value
SELECT * FROM      edw_preprod.dbo.att_recon s
SELECT * FROM      edw_preprod.cognos.att_recon

*/

 SELECT  ISNULL(be_id, ROW_NUMBER() OVER ( ORDER BY row_key )) AS be_id ,
					BE_CD, 
          BE_NAME,
	        AUTO_MTCH_INDIC,
	        BOOK_ITEM,
	        LIRMA_REF_NBR,
	        TRTY_CERT_NBR,
	        UW_YR,
	        LEDGER_KEY,
	        ALLOC_TYP_CD,
         lower(convert(varchar(256),hashbytes('sha2_256',CONCAT_WS(char(7)
                                  , CAST(isnull(be_name, char(2)) as varchar(255))
																  , CAST(isnull(BE_CD, char(2)) as varchar(255))
																  , CAST(isnull(BOOK_ITEM, char(2)) as varchar(255))
																  , CAST(isnull(TRTY_CERT_NBR, char(2)) as varchar(255))
																  , CAST(isnull(UW_YR, char(2)) as varchar(255))
																  --, CAST(isnull(AUTO_MTCH_INDIC, char(2)) as varchar(255))  --excluding this as Phoenix doesn't have it
																  , CAST(isnull(LIRMA_REF_NBR, char(2)) as varchar(255))
                                  ) ) ,2) ) AS hash_value
														--source_key
							FROM    ( SELECT    DISTINCT tt.be_id AS be_id,
									tt.RECON_CD AS row_key,
                  s.BE_CD
                , s.BE_NAME
	              , s.AUTO_MTCH_INDIC
	              , s.BOOK_ITEM
	              , s.LIRMA_REF_NBR
	              , s.TRTY_CERT_NBR
	              , s.UW_YR
	              , s.LEDGER_KEY
	              , s.ALLOC_TYP_CD
						  FROM      AW_STG.kalido.att_recon s
									LEFT JOIN EDW_PREPROD.cognos.att_recon tt ON s.be_cd = tt.RECON_CD
									AND tt.end_date = '9999-12-31'                               
            ) source_data  
    

