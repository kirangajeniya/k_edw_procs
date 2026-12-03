

CREATE VIEW dbo.LOOKUP_AVIATION_POLICY
AS 

 /*****************************************************************************
  **        Name:  dbo.LOOKUP_AVIATION_POLICY
  **        Desc:	
  **
  **        Date:       Author:            Description:
  **        ----------	-----------------  ---------------------------------------
  **        ?           ?                  Initial version.
  **        05/06/2015  Robert Mc Gonigle  Added Aviation Tier type field.
  **                                       AccuRev 1399, INC0203963, CCB #5078.
  **        05/13/2015  Robert Mc Gonigle  Added join to zhavdf00_value to get text
  **                                       value for tier type field.
  **                                       AccuRev 1399, INC0203963, CCB #5078.
  ******************************************************************************/

  SELECT distinct
   CONVERT(VARCHAR(50), MAPORF) COLLATE Latin1_General_CI_AI AS PolicyNumber ,
    CASE WHEN zumy.MYEDDC = 'AVNPOL'
      THEN ISNULL(zhav.AVAVDS, 'Uncoded')
      ELSE 'Uncoded'
    END COLLATE Latin1_General_CI_AI AS [AirlinesTier],
   CASE WHEN zumy.MYEDDC = 'AVNPOL'
                   THEN LTRIM(RTRIM(CONVERT(VARCHAR(50), zumy.MYEDR1)))
                        + LTRIM(RTRIM(CONVERT(VARCHAR(50), zumy.MYEDR2)))
                   ELSE CONVERT(VARCHAR(50), 'Uncoded')
              END COLLATE Latin1_General_CI_AI AS [AgreementName],
			  CONVERT(VARCHAR(20), ledn.NANACD) COLLATE Latin1_General_CI_AI AS [LeaderCode] , -- ZUNI
              CONVERT(VARCHAR(50), LTRIM(RTRIM(ledd.NCLHNM))) COLLATE Latin1_General_CI_AI AS [LeaderName],  -- ZUNI
			  CASE WHEN zumy.MYEDDC = 'AVNPOL'
                   THEN REPLACE(REPLACE(CONVERT(VARCHAR(20), zumy.MYCO01),'Y','Yes'),'N','No')
                   ELSE CONVERT(VARCHAR(20), NULL)
              END COLLATE Latin1_General_CI_AI AS [Autobinding],
			   CASE WHEN zumy.MYEDDC = 'AVNPOL'
                   THEN CONVERT(NUMERIC(12, 4), zumy.MYENU1)
                   ELSE CONVERT(NUMERIC(12, 4),NULL)
              END AS [MaximumLinePercent] ,
			   CASE WHEN zumy.MYEDDC = 'AVNPOL'
                   THEN CONVERT(NUMERIC(12, 4), zumy.MYENU2)
                   ELSE CONVERT(NUMERIC(12, 4),NULL)
              END AS [DifferentialToLeadPercent]  
   FROM 
  SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma -- 
              LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section zusk ON zusk.SKMANU = MAMANU
                                                                AND zusk.SKMASE = mamase
                                                                 AND zusk.SKRECD = 'POL'
              LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail zusf ON zusf.SFMANU = zusk.SKMAnu
                                                                AND zusf.SFMASE = zusk.SKMAse
                                                                AND zusf.SFRKRS = zusk.SKRKRS
              LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zuco ON zusf.SfMANU = zuco.COMANU
                                                                AND zusf.SfMASE = zuco.COMASE
                                                                AND zusf.SfRKRS = zuco.CORKRS
                                                                AND zusf.SFSDSQ = zuco.COSDSQ
															    AND COCTCO = 'data'
                                                                
              LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZHKTDF00_CoverageType zhkt ON zhkt.KTCTCO = zuco.COCTCO
              LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 zum0 ON zuco.COMANU = zum0.M0MANU
                                                                AND zuco.COMASE = zum0.M0MASE
                                                                AND zuco.CORKRS = zum0.M0RKRS
                                                                AND zuco.COSDSQ = zum0.M0SDSQ
                                                                AND zuco.COCVSQ = zum0.M0CVSQ
              LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 zumy ON zum0.M0EDSG = zumy.MYEDSG
			   LEFT OUTER JOIN src_genius_db.dbo.ZUNIDF00_NameInvolvement LED ON LED.NIMANU = zuma.MAMANU
                                                                AND LED.NIMASE = zuma.MAMASE 
                                                                AND LED.NINUCD = 'LED'
              LEFT OUTER JOIN src_genius_db.dbo.ZNNADF00_Name LEDN ON LED.NINACD = LEDN.NANACD
              LEFT OUTER JOIN src_genius_db.dbo.ZNNCDF00_CompanyDetail LEDD ON LEDD.NCNACD = LEDN.NANACD
              LEFT JOIN SRC_GENIUS_DB.dbo.zhavdf00_value zhav
              ON zumy.MYCO02 = zhav.AVAVCD
              AND zhav.AVVLCD = 'TR'
			  WHERE   1 = 1
              AND MAMAC1 IN ( 'AVAS', 'AVGA', 'AVAL' )
			  AND zhkt.KTCTLN IS NOT NULL
	  --ORDER BY 1
              

			  UNION ALL


			   SELECT DISTINCT
              CONVERT(VARCHAR(50), pol.sPolicyReference) COLLATE Latin1_General_CI_AI AS PolicyNumber ,
              CONVERT(VARCHAR(50), ISNULL(at.sDescription, 'Uncoded')) COLLATE Latin1_General_CI_AI AS TierType ,
               CONVERT(VARCHAR(50), pa.sAgreementName) COLLATE Latin1_General_CI_AI AS [AgreementName] ,  
			   CONVERT(VARCHAR(20), ISNULL(ldr.sBrokerCode, '')) COLLATE Latin1_General_CI_AI AS [LeaderCode] , -- ZUNI
              CONVERT(VARCHAR(50), ldr.sContactReference) COLLATE Latin1_General_CI_AI AS [LeaderName] , -- ZUNI
              CASE WHEN CONVERT(VARCHAR(20), pa.bAutoBinding) = '-1' THEN 'Yes'
                   ELSE 'No'
              END COLLATE Latin1_General_CI_AI AS [Autobinding],
			   CONVERT(NUMERIC(12, 4), pa.dMaximumLinePC) AS [MaximumLinePercent] ,
              CONVERT(NUMERIC(12, 4), pa.dDifferenceToLeaderPC) AS [DifferentialToLeadPercent] 
      FROM    SRC_LLOYDS_DB.dbo.Policy pol
              LEFT OUTER JOIN SRC_LLOYDS_DB.dbo.PolicySectionLimit psl ON pol.lpolicykey = psl.lpolicykey
              LEFT OUTER JOIN SRC_LLOYDS_DB.dbo.PolicySectionAviationPeril psap ON psap.lPolicyKey = pol.lPolicyKey
              LEFT OUTER JOIN SRC_LLOYDS_DB.dbo.PolicyActivity pa ON pa.lPolicyKey = pol.lPolicyKey
                                                       AND pa.bLatestVersion = -1
              LEFT OUTER JOIN SRC_LLOYDS_DB.dbo.Contact ldr ON ldr.lContactKey = pa.lLeaderContactKey
              LEFT OUTER JOIN SRC_LLOYDS_DB.dbo.AviationRiskExposure arx ON arx.lAviationRiskExposureKey = psap.lAviationRiskExposureKey
              LEFT OUTER JOIN SRC_LLOYDS_DB.dbo.AviationTier at ON at.lAviationTierKey = pa.lAviationTierKey
              LEFT OUTER JOIN SRC_LLOYDS_DB.dbo.SubDivision dept ON dept.lSubDivisionKey = pa.lActivitySubdivisionKey
              LEFT OUTER JOIN ( SELECT    lpolicykey ,
                                          'LSD'
                                          + CONVERT(VARCHAR(20), loriginalpolicysectionkey) AS PolicySectionDetailCode
                                FROM      SRC_LLOYDS_DB.dbo.Policysection
                              ) ps ON ps.lpolicykey = pol.lpolicykey
      WHERE   1 = 1
              AND dept.scode IN ( 'AVAS', 'AVGA', 'AVAL' )

