
CREATE VIEW cognos.stage_att_brkr
AS

    SELECT  ISNULL(be_id, row_number() OVER ( ORDER BY row_key )) AS be_id ,
            be_cd ,
            be_name ,
			broker_group_code ,
            broker_group ,
	          BROKER_GENERAL_1,
	          BROKER_GENERAL_2,
	          BROKER_TOTAL_REVENUE,
	          BRKR_ADDR_LN_5,
	          BRKR_ADDR_LN_1,
	          BRKR_RPII_FLG,
	          BRKR_ADDR_LN_2,
	          BRKR_ADDR_LN_3,
	          BRKR_ADDR_LN_4,
	          BRKR_REG,
	          BRKR_CTRY,
	          BRKR_NAIC,
	          BRKR_LEGAL_NM,
	          BRKR_ADDR,
	          BRKR_POSTAL_CD,
	          BRKR_PHONE_NBR,
	          BRKR_FAX_NBR,
	          BRKR_AM_BEST,
	          BRKR_FORTUNE_500,
	          BRKR_MKT_CAP,
	          BRKR_ANN_REV,
	          BRKR_TICKER,
	          BRKR_D_AND_B,
	          BRKR_ST,
	          BRKR_ADDR_NM,
	          BROKER_EMAIL,
	          BROKER_ZONE,
	          DRBROKERTYPE,
	          DRBROKERDESIGNATION,
	          DRPARTNERTYPE,
			  broker_type_code,
			  broker_type,
			  role,
			  role_description,
			  CONVERT(NVARCHAR(32),SUBSTRING(HASHBYTES('SHA1', 
                                                             CAST(ISNULL(be_name,0) AS VARCHAR(255)) 
															 + CAST(ISNULL(broker_group_code,0) AS VARCHAR(255))
															 + CAST(ISNULL(broker_group,0) AS VARCHAR(255))
															 + CAST(ISNULL(BROKER_GENERAL_1,0) AS VARCHAR(255))
															 + CAST(ISNULL(BROKER_GENERAL_2,
                                                              0) AS VARCHAR(255))
                                                              + CAST(ISNULL(BROKER_TOTAL_REVENUE,
                                                              0) AS VARCHAR(255))
                                                              + CAST(ISNULL(BRKR_ADDR_LN_5,
                                                              0) AS VARCHAR(255))
                                                              + CAST(ISNULL(BRKR_ADDR_LN_1,
                                                              0) AS VARCHAR(255))
                                                              + CAST(ISNULL(BRKR_RPII_FLG,
                                                              0) AS VARCHAR(255))
                                                              + CAST(ISNULL(BRKR_ADDR_LN_2,
                                                              0) AS VARCHAR(255))
                                                              + CAST(ISNULL(BRKR_ADDR_LN_3,
                                                              0) AS VARCHAR(255))
                                                              + CAST(ISNULL(BRKR_ADDR_LN_4,
                                                              0) AS VARCHAR(255))	          
                                                              + CAST(ISNULL(BRKR_REG,
                                                              0) AS VARCHAR(255))
                                                              + CAST(ISNULL(BRKR_CTRY,
                                                              0) AS VARCHAR(255))
                                                              + CAST(ISNULL(BRKR_NAIC,
                                                              0) AS VARCHAR(255))
                                                              + CAST(ISNULL(BRKR_LEGAL_NM,
                                                              0) AS VARCHAR(255))
                                                              + CAST(ISNULL(BRKR_ADDR,
                                                              0) AS VARCHAR(255))
                                                              + CAST(ISNULL(BRKR_POSTAL_CD,
                                                              0) AS VARCHAR(255))
                                                              + CAST(ISNULL(BRKR_PHONE_NBR,
                                                              0) AS VARCHAR(255))
                                                              + CAST(ISNULL(BRKR_FAX_NBR,
                                                              0) AS VARCHAR(255))
                                                              + CAST(ISNULL(BRKR_AM_BEST,
                                                              0) AS VARCHAR(255))
                                                              + CAST(ISNULL(BRKR_FORTUNE_500,
                                                              0) AS VARCHAR(255))
                                                              + CAST(ISNULL(BRKR_MKT_CAP,
                                                              0) AS VARCHAR(255))
                                                              + CAST(ISNULL(BRKR_ANN_REV,
                                                              0) AS VARCHAR(255))
                                                              + CAST(ISNULL(BRKR_TICKER,
                                                              0) AS VARCHAR(255))
                                                              + CAST(ISNULL(BRKR_D_AND_B,
                                                              0) AS VARCHAR(255))
                                                              + CAST(ISNULL(BRKR_ST,
                                                              0) AS VARCHAR(255))
                                                              + CAST(ISNULL(BRKR_ADDR_NM,
                                                              0) AS VARCHAR(255))
                                                              + CAST(ISNULL(BROKER_EMAIL,
                                                              0) AS VARCHAR(255))
                                                              + CAST(ISNULL(BROKER_ZONE,
                                                              0) AS VARCHAR(255))
                                                              + CAST(ISNULL(DRBROKERTYPE,
                                                              0) AS VARCHAR(255)) 
                                                              + CAST(ISNULL(DRBROKERDESIGNATION,
                                                              0) AS VARCHAR(255))
                                                              + CAST(ISNULL(DRPARTNERTYPE,
                                                              0) AS VARCHAR(255)) 
															  + CAST(ISNULL(broker_type_code,
                                                              0) AS VARCHAR(255)) 
															  + CAST(ISNULL(broker_type,
                                                              0) AS VARCHAR(255)) 
															  + CAST(ISNULL(role,
                                                              0) AS VARCHAR(255)) 
															  + CAST(ISNULL(role_description,
                                                              0) AS VARCHAR(255)) 
                                                              ),1,16),2) as hash_value
    FROM    ( SELECT    DISTINCT tt.be_id AS be_id,
                        tt.brkr_cd AS row_key ,
                        CAST(s.be_cd AS VARCHAR(50)) AS be_cd ,
                        CAST(s.be_name AS VARCHAR(255)) AS be_name,
						s.broker_group_code,
						s.broker_group,
                        s.BROKER_GENERAL_1,
	                      s.BROKER_GENERAL_2,
	                      s.BROKER_TOTAL_REVENUE,
	                      s.BRKR_ADDR_LN_5,
	                      s.BRKR_ADDR_LN_1,
	                      s.BRKR_RPII_FLG,
	                      s.BRKR_ADDR_LN_2,
	                      s.BRKR_ADDR_LN_3,
	                      s.BRKR_ADDR_LN_4,
	                      s.BRKR_REG,
	                      s.BRKR_CTRY,
	                      s.BRKR_NAIC,
	                      s.BRKR_LEGAL_NM,
	                      s.BRKR_ADDR,
	                      s.BRKR_POSTAL_CD,
	                      s.BRKR_PHONE_NBR,
	                      s.BRKR_FAX_NBR,
	                      s.BRKR_AM_BEST,
	                      s.BRKR_FORTUNE_500,
	                      s.BRKR_MKT_CAP,
	                      s.BRKR_ANN_REV,
	                      s.BRKR_TICKER,
	                      s.BRKR_D_AND_B,
	                      s.BRKR_ST,
	                      s.BRKR_ADDR_NM,
	                      s.BROKER_EMAIL,
	                      s.BROKER_ZONE,
	                      s.DRBROKERTYPE,
	                      s.DRBROKERDESIGNATION,
	                      s.DRPARTNERTYPE,
						  s.broker_type_code,
						  s.broker_type,
						  s.role,
						  s.role_description

              FROM      AW_STG.kalido.ATT_brkr s
                        LEFT JOIN EDW_PREPROD.cognos.att_brkr tt ON s.be_cd  = tt.BRKR_CD                                        
            ) source_data  
    

