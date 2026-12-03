

CREATE VIEW [dbo].[LOOKUP_AVIATION_SECTION]
AS

-- this is a view
-- SELECT * FROM EDW_PREPROD.dbo.[LOOKUP_AVIATION_SECTION] where policynumber = 'P03137E13B'
-- section / coverage level

 SELECT DISTINCT



            CONVERT(VARCHAR(20), MAPORF) COLLATE Latin1_General_CI_AI AS PolicyNumber ,
            CONVERT(VARCHAR(50), zusfF05.sfmanu + zusfF05.sfmase
            + zusfF05.SFRKRS + zusfF05.SFSDSQ) COLLATE Latin1_General_CI_AI AS PolicySectionDetailCode ,
            
            CONVERT(VARCHAR(20), zusff05.sfsftl) COLLATE Latin1_General_CI_AI AS Layer ,

			
            CASE WHEN zumyF05INFO.MYEDDC = 'AVNINF'
                 THEN REPLACE(REPLACE(CONVERT(VARCHAR(20), zumyF05INFO.MYCO01),
                                      'Y', 'Yes'), 'N', 'No')
                 ELSE CONVERT(VARCHAR(20), '')
            END COLLATE Latin1_General_CI_AI AS [Accumulate] ,

			--zucoF05.COCTCO ,
			--zucoF05INFO.coctco,

            CASE WHEN zucoF05.COCTCO IN ( 'LCC', 'CARG', 'TRNK', 'PAXC',
                                          'BUSJ', 'BBJ', 'REGC', 'RTWG',
                                          'OFFS', 'CRPM', 'PRDS', 'ARPT',
                                          'ATC', 'REFL', 'GRNH', 'PRMS',
                                          'CNTR', 'HNGK', 'DATA' )
                 THEN CONVERT(VARCHAR(20), zhktF05.KTCTLN)
                 ELSE 'Other Coverages'
            END
COLLATE Latin1_General_CI_AI AS [Description] ,
            CASE WHEN zumyF05.MYEDDC = 'AVPERL'
                 THEN CONVERT(DECIMAL, zumyF05.MYENU1)
                 ELSE CONVERT(DECIMAL, 0)
            END AS [AFV] ,
            CASE WHEN zumyF05.MYEDDC = 'AVPERL'
                 THEN CONVERT(DECIMAL, zumyF05.MYENU5)
                 ELSE CONVERT(DECIMAL, 0)
            END AS [RPKs] ,
            CASE WHEN zumyF05.MYEDDC = 'AVPERL'
                 THEN CONVERT(DECIMAL, zumyF05.MYENU2)
                 ELSE CONVERT(DECIMAL, 0)
            END AS [NumberOfAircraft] ,
            CASE WHEN zumyF05.MYEDDC = 'AVPERL'
                 THEN CONVERT(DECIMAL, zumyF05.MYENU3)
                 ELSE CONVERT(DECIMAL, 0)
            END AS [NumberOfPassengers] ,
            CASE WHEN zumyF05.MYEDDC = 'AVPERL'
                 THEN CONVERT(DECIMAL, zumyF05.MYENU4)
                 ELSE CONVERT(DECIMAL, 0)
            END AS [NumberOfDepartures] ,
            CASE WHEN zumyF05.MYEDDC = 'AVPERL'
                 THEN CONVERT(DECIMAL, zumyF05.MYENU6)
                 ELSE CONVERT(DECIMAL, 0)
            END AS [NumberOfSeats] ,
            CASE WHEN zumyF05.MYEDDC = 'AVPERL'
                 THEN CONVERT(DECIMAL, zumyF05.MYENU7)
                 ELSE CONVERT(DECIMAL, 0)
            END AS [NumberOfHours] ,
            CASE WHEN zumyF05.MYEDDC = 'AVPERL'
                 THEN CONVERT(DECIMAL, zumyF05.MYENU8)
                 ELSE CONVERT(DECIMAL, 0)
            END AS [LoadFactor] ,
            CASE WHEN zumyF05.MYEDDC = 'AVPERL'
                 THEN CONVERT(DECIMAL, zumyF05.MYENU9)
                 ELSE CONVERT(DECIMAL, 0)
            END AS [NumberOfTakeOffs] ,
            CASE WHEN zumyF05.MYEDDC = 'AVPERL'
                 THEN CONVERT(DECIMAL, zumyF05.MYENU0)
                 ELSE CONVERT(DECIMAL, 0)
            END AS [NumberOfOverflights] ,
            CASE WHEN zumyF05.MYEDDC = 'AVPERL'
                 THEN CONVERT(DECIMAL, zumyF05.MYEDR1)
                 ELSE CONVERT(DECIMAL, 0)
            END AS [USGallonage] ,
            CASE WHEN zumyF05.MYEDDC = 'AVPERL'
                 THEN CONVERT(DECIMAL, zumyF05.MYEDR2)
                 ELSE CONVERT(DECIMAL, 0)
            END AS [Turnover] 
			,CONVERT(VARCHAR(20), zusff05.sfsftl) COLLATE Latin1_General_CI_AI AS ExposureDescription
			,CONVERT(VARCHAR(50),c2.c2c2ds) AS ExposureType
			,CONVERT(VARCHAR(50),zhaa.aaaads ) AS RiskLocation
			,CONVERT(VARCHAR(50),zumyF05INFO.MYENU1) AS ExposureChangePercent
			,CONVERT(VARCHAR(50),zumyF05INFO.MYENU2) AS RateChangePercent
			,CONVERT(VARCHAR(50),zumyF05INFO.MYENu3) AS PremiumChangePercent
			,CONVERT(VARCHAR(50),zumyF05INFO.MYENU4) AS ModelPrice
			
    FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma -- F05
            LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section zuskF05 ON zuskF05.SKMANU = MAMANU
                                                              AND zuskF05.SKMASE = mamase
                                                              AND zuskF05.SKRECD = 'F05'
            LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail zusfF05 ON zusfF05.SFMANU = zuskF05.SKMAnu
                                                              AND zusfF05.SFMASE = zuskF05.SKMAse
                                                              AND zusfF05.SFRKRS = zuskF05.SKRKRS
            LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zucoF05 ON zusfF05.SfMANU = zucoF05.COMANU
                                                              AND zusfF05.SfMASE = zucoF05.COMASE
                                                              AND zusfF05.SfRKRS = zucoF05.CORKRS
                                                              AND zusfF05.SFSDSQ = zucoF05.COSDSQ
                                                              AND zucoF05.COCTCO IN (
                                                              'LCC', 'CARG',
                                                              'TRNK', 'PAXC',
                                                              'BUSJ', 'BBJ',
                                                              'REGC', 'RTWG',
                                                              'OFFS', 'CRPM',
                                                              'PRDS', 'ARPT',
                                                              'ATC', 'REFL',
                                                              'GRNH', 'PRMS',
                                                              'CNTR', 'HNGK' )
                                                             -- ,'DATA' )
            LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZHKTDF00_CoverageType zhktF05 ON zhktF05.KTCTCO = zucoF05.COCTCO
            LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 zum0F05 ON zucoF05.COMANU = zum0F05.M0MANU
                                                              AND zucoF05.COMASE = zum0F05.M0MASE
                                                              AND zucoF05.CORKRS = zum0F05.M0RKRS
                                                              AND zucoF05.COSDSQ = zum0F05.M0SDSQ
                                                              AND zucoF05.COCVSQ = zum0F05.M0CVSQ
            LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 zumyF05 ON zum0F05.M0EDSG = zumyF05.MYEDSG
            LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zucoF05INFO ON zusfF05.SfMANU = zucoF05INFO.COMANU
                                                              AND zusfF05.SfMASE = zucoF05INFO.COMASE
                                                              AND zusfF05.SfRKRS = zucoF05INFO.CORKRS
                                                              AND zusfF05.SFSDSQ = zucoF05INFO.COSDSQ
                                                              AND zucoF05INFO.COCTCO IN (
                                                              'INFO' )
            LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 zum0F05INFO ON zucoF05INFO.COMANU = zum0F05INFO.M0MANU
                                                              AND zucoF05INFO.COMASE = zum0F05INFO.M0MASE
                                                              AND zucoF05INFO.CORKRS = zum0F05INFO.M0RKRS
                                                              AND zucoF05INFO.COSDSQ = zum0F05INFO.M0SDSQ
                                                              AND zucoF05INFO.COCVSQ = zum0F05INFO.M0CVSQ
            LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 zumyF05INFO ON zum0F05INFO.M0EDSG = zumyF05INFO.MYEDSG
            LEFT OUTER JOIN src_genius_db.dbo.ZUNIDF00_NameInvolvement LED ON LED.NIMANU = zuma.MAMANU
                                                              AND LED.NIMASE = zuma.MAMASE 
                                                              AND LED.NINUCD = 'LED'
            LEFT OUTER JOIN src_genius_db.dbo.ZNNADF00_Name LEDN ON LED.NINACD = LEDN.NANACD
            LEFT OUTER JOIN src_genius_db.dbo.ZNNCDF00_CompanyDetail LEDD ON LEDD.NCNACD = LEDN.NANACD
								-- POL
            LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUSKDF00_Section zuskPOL ON zuskPOL.SKMANU = MAMANU
                                                              AND zuskPOL.SKMASE = mamase
                                                              AND zuskpol.SKRECD = 'POL'
            LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail zusfPOL ON zusfPOL.SFMANU = zuskPOL.SKMAnu
                                                              AND zusfPOL.SFMASE = zuskPOL.SKMAse
                                                              AND zusfPOL.SFRKRS = zuskPOL.SKRKRS
            LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zucoPOL ON zusfPOL.SfMANU = zucoPOL.COMANU
                                                              AND zusfPOL.SfMASE = zucoPOL.COMASE
                                                              AND zusfPOL.SfRKRS = zucoPOL.CORKRS
                                                              AND zusfPOL.SFSDSQ = zucoPOL.COSDSQ
                                                              AND zucoPOL.COCTCO IN( 'DATA')
            LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZHKTDF00_CoverageType zhktPOL ON zhktPOL.KTCTCO = zucoPOL.COCTCO
            LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 zum0POL ON zucoPOL.COMANU = zum0POL.M0MANU
                                                              AND zucoPOL.COMASE = zum0POL.M0MASE
                                                              AND zucoPOL.CORKRS = zum0POL.M0RKRS
                                                              AND zucoPOL.COSDSQ = zum0POL.M0SDSQ
                                                              AND zucoPOL.COCVSQ = zum0POL.M0CVSQ
            LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 zumyPOL ON zum0POL.M0EDSG = zumyPOL.MYEDSG
			LEFT Outer JOIN SRC_GENIUS_DB.dbo.ZHC2DF00_Class2 c2 ON c2.C2C2CD = zusff05.SFC2CD
			LEFT OUTER JOIN src_genius_db.dbo.ZHAADF00_Area zhaa ON zhaa.aaaacd = zusff05.SFA2CD
    WHERE   1 = 1
            AND MAMAC1 IN ( 'AVAS', 'AVGA', 'AVAL' )

--AND maporf = 'P019435/001'            
AND zhktpol.KTCTLN IS NOT NULL
--AND zhktF05.KTCTLN IS NOT NULL
--			ORDER BY 1,2

			
			UNION ALL 


			 SELECT DISTINCT
            CONVERT(VARCHAR(20), pol.sPolicyReference) COLLATE Latin1_General_CI_AI AS PolicyNumber ,
            CONVERT(VARCHAR(50), ps.PolicySectionDetailCode) COLLATE Latin1_General_CI_AI AS PolicySectionDetailCode ,
            CONVERT(VARCHAR(20), psx.sSectionReference) COLLATE Latin1_General_CI_AI AS Layer ,
            CASE WHEN ISNULL(CONVERT(VARCHAR(10), psl.lAccumulateKey), 'No') = '2'
                 THEN 'Yes'
                 ELSE 'No'
            END COLLATE Latin1_General_CI_AI AS [Accumulate] ,
            CONVERT(VARCHAR(20), arx.sDescription) COLLATE Latin1_General_CI_AI AS [Description] ,
            CONVERT(DECIMAL, psap.nAFV) AS [AFV] ,
            CONVERT(DECIMAL, psap.nRPK) AS [RPKs] ,
            CONVERT(DECIMAL, psap.nNumberOfAircraft) AS [NumberOfAircraft] ,
            CONVERT(DECIMAL, psap.nNumberOfPassengers) AS [NumberOfPassengers] ,
            CONVERT(DECIMAL, psap.nNumberOfDepartures) AS [NumberOfDepartures] ,
            CONVERT(DECIMAL, psap.nNumberOfSeats) AS [NumberOfSeats] ,
            CONVERT(DECIMAL, psap.nNumberOfHours) AS [NumberOfHours] ,
            CONVERT(DECIMAL, psap.dLoadFactor) AS [LoadFactor] ,
            CONVERT(DECIMAL, psap.nNumberOfTakeOffAndLanding) AS [NumberOfTakeOffs] ,
            CONVERT(DECIMAL, psap.nNumberOfOverflights) AS [NumberofOverflights] ,
            CONVERT(DECIMAL, psap.dUSGallonage) AS [USGallonage] ,
            CONVERT(DECIMAL, psap.nNumberOfOverflights) AS [Turnover] 
			,CONVERT(VARCHAR(50),NULL) AS ExposureDescription
			,CONVERT(VARCHAR(50),NULL) AS ExposureType
			,CONVERT(VARCHAR(50),NULL) AS RiskLocation
			,CONVERT(VARCHAR(50),NULL) AS ExposureChangePercent
			,CONVERT(VARCHAR(50),NULL) AS RateChangePercent
			,CONVERT(VARCHAR(50),NULL) AS PremiumChangePercent
			,CONVERT(VARCHAR(50),NULL) AS ModelPrice

    FROM    SRC_LLOYDS_DB.dbo.Policy pol
            LEFT OUTER JOIN SRC_LLOYDS_DB.dbo.PolicySectionLimit psl ON pol.lpolicykey = psl.lpolicykey

			-- get latest
			LEFT OUTER JOIN SRC_LLOYDS_DB.dbo.PolicySection psx on psx.lPolicyActivityKey = pol.lActivePolicyActivityKey

			
            LEFT OUTER JOIN SRC_LLOYDS_DB.dbo.PolicySectionAviationPeril psap ON psap.lPolicyKey = pol.lPolicyKey AND psx.lPolicySectionKey = psap.lPolicySectionKey

            LEFT OUTER JOIN SRC_LLOYDS_DB.dbo.PolicyActivity pa ON pa.lPolicyKey = pol.lPolicyKey
                                                     AND pa.bLatestVersion = -1
            LEFT OUTER JOIN SRC_LLOYDS_DB.dbo.Contact ldr ON ldr.lContactKey = pa.lLeaderContactKey
            LEFT OUTER JOIN SRC_LLOYDS_DB.dbo.AviationRiskExposure arx ON arx.lAviationRiskExposureKey = psap.lAviationRiskExposureKey
            LEFT OUTER JOIN SRC_LLOYDS_DB.dbo.SubDivision dept ON dept.lSubDivisionKey = pa.lActivitySubdivisionKey
            LEFT OUTER JOIN ( SELECT    lpolicykey ,
                                        'LSD'
                                        + CONVERT(VARCHAR(20), loriginalpolicysectionkey) AS PolicySectionDetailCode
                              FROM      SRC_LLOYDS_DB.dbo.Policysection
                            ) ps ON ps.lpolicykey = pol.lpolicykey
    WHERE   1 = 1
            AND dept.scode IN ( 'AVAS', 'AVGA', 'AVAL' )



