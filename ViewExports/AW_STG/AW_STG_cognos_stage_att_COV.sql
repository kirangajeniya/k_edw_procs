
CREATE VIEW cognos.stage_att_COV
AS

 SELECT  ISNULL(be_id, ROW_NUMBER() OVER ( ORDER BY row_key )) AS be_id ,
					PolicyCode,
					SectionCode,
					SectionDetailCode,
					be_cd,
					COV_ENDRSMT_NUM,
					BE_NAME,
					COV_CAT,
					MSTR_PLCY_CD,
					COV_TYPE,
					COV_START_DT,
					COV_END_DT,
					Kalido_TransactionDateTime,
					COV_ORIG_CURR,
					DED1_CURR,
					DED2_CURR,
					COV_PREM_RT,
					COV_PREM,
					COV_PREM_USD,
					COV_EXCH_RT,
					COV_RTNG_BASIS_AMT,
					COV_LIMIT_AMT,
					COV_LIMIT_USD,
					COV_DED1,
					COV_DED1_USD,
					COV_DED2,
					COV_DED2_USD,
					COV_FLG_1,
					COV_FLG_2,
					COV_FLG_3,
					COV_NBR_1,
					COV_EXT_CD_1,
					COV_EXT_CD_2,
					COV_EXT_DT_1,
					COV_EXT_DT_2,
					COV_EXT_DT_3,
					COV_EXT_DT_4,
					COV_EXT_NBR_1,
					COV_EXT_NBR_2,
					COV_EXT_NBR_3,
					COV_EXT_NBR_4,
					COV_EXT_NBR_5,
					COV_EXT_NBR_6,
					COV_NARTVE,
					COV_EXT_REF_1,
					COV_EXT_REF_2,
					COV_ProductCode,
					COV_POLL_CD,
					COV_IND_CLASS,
					NJ_SURPLUS,
					AUDITABLE,
					ADMITTED,
					EXEMPT,
					SUBPROD_COMMISSION_PCT,
					LOWER(CONVERT(VARCHAR(32),HASHBYTES('SHA1',
                                                             ( be_name 
															    +  CAST(ISNULL(PolicyCode, 0) AS VARCHAR(255))
																+  CAST(ISNULL(SectionCode, 0) AS VARCHAR(255))
																+  CAST(ISNULL(SectionDetailCode, 0) AS VARCHAR(255))
																--+  CAST(ISNULL(BE_ID, 0) AS VARCHAR(255))
																+  CAST(ISNULL(COV_ENDRSMT_NUM, 0) AS VARCHAR(255))  -- excluding this was causing duplicates RMG 03/11/2020
																+  CAST(ISNULL(COV_CAT, 0) AS VARCHAR(255))
																+  CAST(ISNULL(MSTR_PLCY_CD, 0) AS VARCHAR(255))
																+  CAST(ISNULL(COV_TYPE, 0) AS VARCHAR(255))
																+  CAST(ISNULL(COV_START_DT, 0) AS VARCHAR(255))
																+  CAST(ISNULL(COV_END_DT, 0) AS VARCHAR(255))
																+  CAST(ISNULL(Kalido_TransactionDateTime, 0) AS VARCHAR(255))
																+  CAST(ISNULL(COV_ORIG_CURR, 0) AS VARCHAR(255))
																+  CAST(ISNULL(DED1_CURR, 0) AS VARCHAR(255))
																+  CAST(ISNULL(DED2_CURR, 0) AS VARCHAR(255))
																+  CAST(ISNULL(COV_PREM_RT, 0) AS VARCHAR(255))
																+  CAST(ISNULL(COV_PREM, 0) AS VARCHAR(255))
																+  CAST(ISNULL(COV_PREM_USD, 0) AS VARCHAR(255))
																+  CAST(ISNULL(COV_EXCH_RT, 0) AS VARCHAR(255))
																+  CAST(ISNULL(COV_RTNG_BASIS_AMT, 0) AS VARCHAR(255))
																+  CAST(ISNULL(COV_LIMIT_AMT, 0) AS VARCHAR(255))
																+  CAST(ISNULL(COV_LIMIT_USD, 0) AS VARCHAR(255))
																+  CAST(ISNULL(COV_DED1, 0) AS VARCHAR(255))
																+  CAST(ISNULL(COV_DED1_USD, 0) AS VARCHAR(255))
																+  CAST(ISNULL(COV_DED2, 0) AS VARCHAR(255))
																+  CAST(ISNULL(COV_DED2_USD, 0) AS VARCHAR(255))
																+  CAST(ISNULL(COV_FLG_1, 0) AS VARCHAR(255))
																+  CAST(ISNULL(COV_FLG_2, 0) AS VARCHAR(255))
																+  CAST(ISNULL(COV_FLG_3, 0) AS VARCHAR(255))
																+  CAST(ISNULL(COV_NBR_1, 0) AS VARCHAR(255))
																+  CAST(ISNULL(COV_EXT_CD_1, 0) AS VARCHAR(255))
																+  CAST(ISNULL(COV_EXT_CD_2, 0) AS VARCHAR(255))
																+  CAST(ISNULL(COV_EXT_DT_1, 0) AS VARCHAR(255))
																+  CAST(ISNULL(COV_EXT_DT_2, 0) AS VARCHAR(255))
																+  CAST(ISNULL(COV_EXT_DT_3, 0) AS VARCHAR(255))
																+  CAST(ISNULL(COV_EXT_DT_4, 0) AS VARCHAR(255))
																+  CAST(ISNULL(COV_EXT_NBR_1, 0) AS VARCHAR(255))
																+  CAST(ISNULL(COV_EXT_NBR_2, 0) AS VARCHAR(255))
																+  CAST(ISNULL(COV_EXT_NBR_3, 0) AS VARCHAR(255))
																+  CAST(ISNULL(COV_EXT_NBR_4, 0) AS VARCHAR(255))
																+  CAST(ISNULL(COV_EXT_NBR_5, 0) AS VARCHAR(255))
																+  CAST(ISNULL(COV_EXT_NBR_6, 0) AS VARCHAR(255))
																+  CAST(ISNULL(COV_NARTVE, 0) AS VARCHAR(255))
																+  CAST(ISNULL(COV_EXT_REF_1, 0) AS VARCHAR(255))
																+  CAST(ISNULL(COV_EXT_REF_2, 0) AS VARCHAR(255))
																+  CAST(ISNULL(COV_ProductCode, 0) AS VARCHAR(255))
																+  CAST(ISNULL(COV_POLL_CD, 0) AS VARCHAR(255))
																+  CAST(ISNULL(COV_IND_CLASS, 0) AS VARCHAR(255))
																+  CAST(ISNULL(NJ_SURPLUS, 0) AS VARCHAR(255))
																+  CAST(ISNULL(AUDITABLE, 0) AS VARCHAR(255))
																+  CAST(ISNULL(ADMITTED, 0) AS VARCHAR(255))
																+  CAST(ISNULL(EXEMPT, 0) AS VARCHAR(255))
																+  CAST(ISNULL(SUBPROD_COMMISSION_PCT, 0) AS VARCHAR(255))	)), 2)) AS hash_value,
														source_key
							FROM    ( SELECT    DISTINCT tt.be_id AS be_id,
									tt.COV_cd AS row_key,
									s.PolicyCode,
									s.SectionCode,
									s.SectionDetailCode,
									s.be_cd ,
									s.COV_ENDRSMT_NUM,
									s.BE_NAME,
									s.COV_CAT,
									s.MSTR_PLCY_CD,
									s.COV_TYPE,
									s.COV_START_DT,
									s.COV_END_DT,
									s.Kalido_TransactionDateTime,
									s.COV_ORIG_CURR,
									s.DED1_CURR,
									s.DED2_CURR,
									s.COV_PREM_RT,
									s.COV_PREM,
									s.COV_PREM_USD,
									s.COV_EXCH_RT,
									s.COV_RTNG_BASIS_AMT,
									s.COV_LIMIT_AMT,
									s.COV_LIMIT_USD,
									s.COV_DED1,
									s.COV_DED1_USD,
									s.COV_DED2,
									s.COV_DED2_USD,
									CASE WHEN s.COV_FLG_1 = '' THEN '0' ELSE s.COV_FLG_1 END AS COV_FLG_1,
									CASE WHEN s.COV_FLG_2 = '' THEN '0' ELSE s.COV_FLG_2 END AS COV_FLG_2,
									CASE WHEN s.COV_FLG_3 = '' THEN '0' ELSE s.COV_FLG_3 END AS COV_FLG_3,
									s.COV_NBR_1,
									s.COV_EXT_CD_1,
									s.COV_EXT_CD_2,
									s.COV_EXT_DT_1,
									s.COV_EXT_DT_2,
									s.COV_EXT_DT_3,
									s.COV_EXT_DT_4,
									s.COV_EXT_NBR_1,
									s.COV_EXT_NBR_2,
									s.COV_EXT_NBR_3,
									s.COV_EXT_NBR_4,
									s.COV_EXT_NBR_5,
									s.COV_EXT_NBR_6,
									CASE WHEN s.COV_NARTVE IS NULL THEN 'Uncoded' ELSE s.COV_NARTVE END AS COV_NARTVE,
									s.COV_EXT_REF_1,
									s.COV_EXT_REF_2,
									s.COV_ProductCode,
									s.COV_POLL_CD,
									s.COV_IND_CLASS,
									s.NJ_SURPLUS,
									CASE WHEN s.AUDITABLE = '' THEN 'Uncoded' ELSE s.AUDITABLE END AS AUDITABLE,
									CASE WHEN s.ADMITTED = '' THEN 'Uncoded' ELSE s.ADMITTED END AS ADMITTED,
									CASE WHEN s.EXEMPT = '' THEN 'Uncoded' ELSE s.EXEMPT END AS EXEMPT,
									ISNULL(s.SUBPROD_COMMISSION_PCT,'0') AS SUBPROD_COMMISSION_PCT,
									s.source_key
						  FROM      AW_STG.kalido.ATT_COV s
									LEFT JOIN EDW_PREPROD.cognos.att_COV tt ON s.be_cd  = tt.COV_CD      
									--AND s.COV_ENDRSMT_NUM = tt.COV_ENDRSMT_NUM   -- this join is no longer needed RMG 03/11/2020
									AND s.source_key = tt.source_key  
									AND tt.end_date = '9999-12-31'                               
            ) source_data  
    

