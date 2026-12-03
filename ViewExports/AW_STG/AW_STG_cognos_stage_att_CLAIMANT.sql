
CREATE VIEW cognos.stage_att_CLAIMANT
AS

    SELECT  ISNULL(be_id, row_number() OVER ( ORDER BY row_key )) AS be_id ,
			be_cd ,
			be_name,
			[CLMT_LGL_NAME],
			[CLMT_ADDR_NM] ,
			[CLMT_ADDR] ,
			[CLMT_ADDR_LINE1] ,
			[CLMT_ADDR_LINE2] ,
			[CLMT_ADDR_LINE3] ,
			[CLMT_ADDR_LINE4] ,
			[CLMT_ADDR_LINE5] ,
			[CLMT_D_AND_B] ,
			[CLMT_DOM_RGN_CD] ,
			[CLMT_DOM_REG_NM] ,
			[CLMT_DOM_CTRY_CD],
			[CLMT_DOM_CTRY_NM],
			[CLMT_DOM_ST_CD] ,
			[CLMT_DOM_ST_NM] ,
			[CLMT_POST_CD] ,
			[CLMT_FORTUNE_500] ,
			[CLMT_NAIC] ,
			[CLMT_MKT_CAP] ,
			[CLMT_ANN_REV] ,
			[CLMT_PHONE_NBR] ,
			[CLMT_FAX_NBR] ,
			[CLMT_SIC_CD] ,
			LOWER(CONVERT(VARCHAR(32),HashBytes('SHA1',
                                                             ( be_name 
															  + CAST(ISNULL([CLMT_LGL_NAME],0) AS VARCHAR(255))
															  + CAST(ISNULL([CLMT_ADDR_NM],0) AS VARCHAR(255))
															  + CAST(ISNULL([CLMT_ADDR],0) AS VARCHAR(255))
															  + CAST(ISNULL([CLMT_ADDR_LINE1],0) AS VARCHAR(255))
															  + CAST(ISNULL([CLMT_ADDR_LINE2],0) AS VARCHAR(255))
															  + CAST(ISNULL([CLMT_ADDR_LINE3],0) AS VARCHAR(255))
															  + CAST(ISNULL([CLMT_ADDR_LINE4],0) AS VARCHAR(255))
															  + CAST(ISNULL([CLMT_ADDR_LINE5],0) AS VARCHAR(255))
															  + CAST(ISNULL([CLMT_D_AND_B],0) AS VARCHAR(255)) 
															  + CAST(ISNULL([CLMT_DOM_RGN_CD],0) AS VARCHAR(255))
															  + CAST(ISNULL([CLMT_DOM_REG_NM],0) AS VARCHAR(255))
															  + CAST(ISNULL([CLMT_DOM_CTRY_CD],0) AS VARCHAR(255))
															  + CAST(ISNULL([CLMT_DOM_CTRY_NM],0) AS VARCHAR(255))
															  + CAST(ISNULL([CLMT_DOM_ST_CD],0) AS VARCHAR(255))
															  + CAST(ISNULL([CLMT_DOM_ST_NM],0) AS VARCHAR(255))
															  + CAST(ISNULL([CLMT_POST_CD],0) AS VARCHAR(255))
															  + CAST(ISNULL([CLMT_FORTUNE_500],0) AS VARCHAR(255))
															  + CAST(ISNULL([CLMT_NAIC],0) AS VARCHAR(255))
															  + CAST(ISNULL([CLMT_MKT_CAP],0) AS VARCHAR(255))
															  + CAST(ISNULL([CLMT_ANN_REV],0) AS VARCHAR(255))
															  + CAST(ISNULL([CLMT_PHONE_NBR],0) AS VARCHAR(255))
															  + CAST(ISNULL([CLMT_FAX_NBR],0) AS VARCHAR(255))
															  + CAST(ISNULL([CLMT_SIC_CD],0) AS VARCHAR(255)) )), 2)) AS hash_value
    FROM    ( SELECT    DISTINCT tt.be_id AS be_id,
                        tt.CLMT_CODE AS row_key ,
                        CAST(s.be_cd AS VARCHAR(50)) AS be_cd ,
                        CAST(s.be_name AS VARCHAR(255)) AS be_name,
						s.LegalName AS [CLMT_LGL_NAME],
						s.AddressName AS [CLMT_ADDR_NM],
						s.Address AS [CLMT_ADDR],
						s.AddressLine1 AS [CLMT_ADDR_LINE1],
						s.AddressLine2 AS [CLMT_ADDR_LINE2],
						s.AddressLine3 AS [CLMT_ADDR_LINE3],
						s.AddressLine4 AS [CLMT_ADDR_LINE4],
						s.AddressLine5 AS [CLMT_ADDR_LINE5],
						s.DunnandBradstreetNumber AS [CLMT_D_AND_B],
						s.DomicileRegion AS [CLMT_DOM_RGN_CD],
						s.DomicileRegionName AS [CLMT_DOM_REG_NM],
						s.DomicileCountry AS [CLMT_DOM_CTRY_CD],
						s.DomicileCountryName AS [CLMT_DOM_CTRY_NM],
						s.DomicileState AS [CLMT_DOM_ST_CD],
						s.DomicileStateName AS [CLMT_DOM_ST_NM],
						s.PostalCode AS [CLMT_POST_CD],
						s.Fortune500 AS [CLMT_FORTUNE_500],
						s.NAIC AS [CLMT_NAIC],
						s.MarketCapital AS [CLMT_MKT_CAP],
						s.AnnualRevenue AS [CLMT_ANN_REV],
						s.PhoneNumber AS [CLMT_PHONE_NBR],
						s.FaxNumber AS [CLMT_FAX_NBR],
						s.SICCode AS [CLMT_SIC_CD]
              FROM      AW_STG.kalido.ATT_CLAIMANT s
                        LEFT JOIN EDW_PREPROD.cognos.att_CLAIMANT tt ON s.be_cd  = tt.CLMT_CODE                                        
            ) source_data  
    

