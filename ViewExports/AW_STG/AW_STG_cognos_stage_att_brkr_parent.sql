
CREATE VIEW cognos.stage_att_brkr_parent
AS

    SELECT  ISNULL(be_id, row_number() OVER ( ORDER BY row_key )) AS be_id ,
            be_CD ,
            be_name ,
          lower(convert(varchar(256),hashbytes('sha2_256',CONCAT_WS(char(7)
                                , isnull(be_name, char(2))
                                  , CAST(ISNULL(BE_CD, char(2)) AS VARCHAR(255))
														      ) ) ,2) ) AS hash_value
    FROM    ( SELECT    DISTINCT tt.be_id AS be_id,
                        tt.BRKR_PARENT_CD AS row_key ,
                        CAST(s.be_CD AS VARCHAR(50)) AS be_CD ,
                        CAST(s.be_name AS VARCHAR(255)) AS be_name
              FROM      AW_STG.kalido.att_brkr_parent s
                        LEFT JOIN EDW_PREPROD.cognos.att_brkr_parent tt ON s.be_CD  = tt.BRKR_PARENT_CD                                        
            ) source_data  
    

