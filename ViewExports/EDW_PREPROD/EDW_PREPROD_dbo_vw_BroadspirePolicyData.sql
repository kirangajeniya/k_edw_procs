
CREATE VIEW [dbo].[vw_BroadspirePolicyData]
AS
	
	--**********************************************************************************************
	--June-02-2026 #HOTFIX# Sukulkarni INC001954: CHG0032171  Wrap the length expression with a NULLIF  to handle cases where '/' is absent in Policy Numbers
	--***********************************************************************************************
    
	SELECT DISTINCT
            '1.23' FileFormatVersion ,
            '9246444' + REPLICATE(' ', 3) LocationParentAHSId ,
            REPLICATE(' ', 10) PolicyAHSId ,

/*
1.  If the carrier number is Darwin National Assurance (AWA02) and Line of Business is equal to Auto Liability, then use 
Location Program Number 029084 and 
ContractNumber of 797955 

2.  If the carrier number is Darwin National Assurance (AWA02) and Line of Business is equal to General Liability, then use 
Location Program Number 029085 and 
ContractNumber of 797954 

3.  For all other carriers, use Location Program Number: 
       a. Workers' Compensation (includes DBA/FVWC): '029005' 
       b. Auto Liability: '029083' 
       c. General Liability: '029040' 
	  
	   029005: Contract 799985 
029083: Contract 797956 
029040: Contract 799870



*/
            CASE WHEN mpd.INSRD_CD = 'DNA'
                 THEN CASE WHEN PLCY_LOB_NAME IN ( 'Primary Auto Liability' )
                           THEN '797955'
                           WHEN PLCY_LOB_NAME IN ( 'Primary General Liability' )
                           THEN '797954'
                           ELSE '799985'
                      END
                 ELSE CASE WHEN PLCY_LOB_NAME = 'Primary Auto Liability'
                           THEN '797956'
                           WHEN PLCY_LOB_NAME = 'Primary General Liability'
                           THEN '799870'
                           WHEN PLCY_LOB_NAME IN (
                                'Foreign Voluntary Workers Compensation',
                                'Defense Base Act','Foreign Casualty' ) THEN '799985'
                      END
            END + REPLICATE(' ', 4) ContractNumber ,
		--mpd.plcy_nbr,
            --**********************************************************************************************
			--INC001954: CHG0032171  Wrap the length expression with a NULLIF  to handle cases where '/' is absent in Policy Numbers
			--***********************************************************************************************
            --REPLACE(LEFT(mpd.PLCY_NBR, CHARINDEX('/', mpd.PLCY_NBR, 1) - 1),
            --        '-', '-') + REPLICATE(' ',
            --                              40 - LEN(REPLACE(LEFT(mpd.PLCY_NBR,
            --                                                  CHARINDEX('/',
            --                                                  mpd.PLCY_NBR, 1)
            --                                                  - 1), '-', '-'))) PolicyNumber ,
			LEFT(mpd.PLCY_NBR, ISNULL(NULLIF(CHARINDEX('/', mpd.PLCY_NBR, 1), 0) - 1, LEN(mpd.PLCY_NBR)))
			-- PolicyNumber: always 40 chars, padded with spaces
				+ REPLICATE(' ', 40 - LEN(LEFT(mpd.PLCY_NBR, ISNULL(NULLIF(CHARINDEX('/', mpd.PLCY_NBR, 1), 0) - 1, LEN(mpd.PLCY_NBR))))) AS PolicyNumber , --Wrapping wih NULLIF
            FORMAT(mpd.INCEPT__1, 'MM-dd-yyyy', 'en-US') PolicyEffectiveDate ,
            FORMAT(mpd.EXP__1, 'MM-dd-yyyy', 'en-US') PolicyExpirationDate ,
            REPLICATE(' ', 10) CancellationDate ,
            'P' ServiceLayer ,
            'IN' ServiceType ,
            REPLICATE(' ', 13) PolicyCap ,
            REPLICATE(' ', 13) PolicyLossLimit ,
/*
"AL=Auto Liability
PD=Auto Physical Damage
GK=Garage Keepers
EAL=Excess Auto Liability
EPD=Excess Physical Damage
EGK=Excess Garage Keepers
GLG=General Liability General
GLM=General Liability Malpractice
GLP=General Liability Product
EGLG=Excess General Liability General
EGLM=Excess General Liability Malpratice
EGLP=Excess General Liability Product
WC=Workers' Compensation
EL=Employers Liability
ENS=Employers Non Subscriber
EWC=Excess Workers' Compensation
EEL=Excess Employers Liability"

*/
            CASE WHEN attp.POLICY_SOURCE = 'Dragon' AND mapDragon.BroadspireCoverageType IS NULL
					THEN 'XXXX' + REPLICATE(' ', 26)
				 WHEN attp.POLICY_SOURCE = 'Dragon'
					THEN mapDragon.BroadspireCoverageType + REPLICATE(' ',30 - LEN(mapDragon.BroadspireCoverageType))				 				 
                 WHEN attp.POLICY_SOURCE = 'Genius' AND mapGenius.BroadspireCoverageType IS NULL
					THEN 'XXXX' + REPLICATE(' ', 26)
				 WHEN attp.POLICY_SOURCE = 'Genius'
					THEN mapGenius.BroadspireCoverageType + REPLICATE(' ', 30- LEN(mapGenius.BroadspireCoverageType))				 				 
                 ELSE 'XXXX' + REPLICATE(' ', 26)
            END COLLATE Latin1_General_CI_AI CoverageType ,

        --rs.coverage ,
        --attp.dr ,
        --'**TBD**' + REPLICATE(' ', 23) CoverageType ,
            FORMAT(mpd.INCEPT__1, 'MM-dd-yyyy', 'en-US') PCoverageEffectiveDate ,
            FORMAT(mpd.EXP__1, 'MM-dd-yyyy', 'en-US') CoverageExpirationDate ,
            REPLICATE(' ', 13) SelfInsuredRetention ,
            REPLICATE(' ', 13) LargeDeductible ,
            CASE WHEN RISK_LOC_ST_CD = 'MISC'
                 THEN st.[State Code] COLLATE Latin1_General_CI_AI
                 ELSE RISK_LOC_ST_CD COLLATE Latin1_General_CI_AI
            END PolicyCoverageState ,
            CASE WHEN LEN(LTRIM(RTRIM(mpd.INSRD_LEGAL_NM))) > 80
                 THEN LEFT(LTRIM(RTRIM(mpd.INSRD_LEGAL_NM)), 80)
                 ELSE LTRIM(RTRIM(mpd.INSRD_LEGAL_NM)) + REPLICATE(' ',
                                                              80
                                                              - LEN(LTRIM(RTRIM(mpd.INSRD_LEGAL_NM))))
            END COLLATE SQL_Latin1_General_CP1253_CI_AI CarrierUnderwritingCompany ,
            
/*
AWA01 = Allied World Assurance Underwriting Co
AWA02 = Darwin National Assurance
Note: Any other underwriters will need to be loaded to our system and assigned a carrier code."
*/
            CASE WHEN mpd.INSRD_CD = 'AWAU' THEN 'AWA01' + REPLICATE(' ', 25)
                 WHEN mpd.INSRD_CD = 'DNA' THEN 'AWA02' + REPLICATE(' ', 25)
                 WHEN mpd.INSRD_CD = 'AWRE' THEN 'AWA03' + REPLICATE(' ', 25)
                 WHEN mpd.INSRD_CD = 'NUIC' THEN 'AWA04' + REPLICATE(' ', 25)
                 ELSE LTRIM(RTRIM(mpd.INSRD_CD)) + REPLICATE(' ',
                                                             30
                                                             - LEN(LTRIM(RTRIM(mpd.INSRD_CD))))
            END CarrierNumber ,
            REPLICATE(' ', 4) ClassCode ,
            REPLICATE(' ', 60) ClassCodeDescription ,
            REPLICATE(' ', 30) AgentProducerCode ,
            REPLICATE(' ', 41) AgentName ,
            REPLICATE(' ', 41) AgentAddress ,
            REPLICATE(' ', 41) AgentCity ,
            REPLICATE(' ', 2) AgentState ,
            REPLICATE(' ', 9) AgentZipcode ,
            REPLICATE(' ', 14) AgentPhone ,
            REPLICATE(' ', 10) AgentFax ,
            REPLICATE(' ', 80) AgentEmail ,
            CASE WHEN LEN(LTRIM(RTRIM(mpd.ASSRD_LEGAL_NM))) > 50
                 THEN LEFT(LTRIM(RTRIM(mpd.ASSRD_LEGAL_NM)), 50)
                 ELSE LTRIM(RTRIM(mpd.ASSRD_LEGAL_NM)) + REPLICATE(' ',
                                                              50
                                                              - LEN(LTRIM(RTRIM(mpd.ASSRD_LEGAL_NM))))
            END COLLATE SQL_Latin1_General_CP1253_CI_AI LOCATIONNAME ,
/*
CASE 
WHEN LEN(mpd.ASSRD_ADDR_1 ) > 50 THEN LEFT( mpd.ASSRD_ADDR_1 ,50)
ELSE mpd.ASSRD_ADDR_1 + REPLICATE(' ',50-LEN(mpd.ASSRD_ADDR_1 ))
END LocationAddress,
CASE 
WHEN LEN(mpd.ASSRD_ADDR_2 ) > 50 THEN LEFT( mpd.ASSRD_ADDR_2 ,50)
ELSE mpd.ASSRD_ADDR_2 + REPLICATE(' ',50-LEN(mpd.ASSRD_ADDR_2 ))
END 
LocationAddress2,
CASE 
WHEN LEN(mpd.ASSRD_ADDR_3 ) > 30 THEN LEFT( mpd.ASSRD_ADDR_3 ,30)
ELSE mpd.ASSRD_ADDR_3 + REPLICATE(' ',30-LEN(mpd.ASSRD_ADDR_3 ))
END 
LocationCity,
st.[State Code] LocationState,
mpd.ASSRD_POSTAL_CD LocationZip,
*/
            REPLICATE(' ', 50) LocationAddress ,
            REPLICATE(' ', 50) LocationAddress2 ,
            REPLICATE(' ', 30) LocationCity ,
            CASE WHEN RISK_LOC_ST_CD = 'MISC'
                 THEN st.[State Code] COLLATE Latin1_General_CI_AI
                 ELSE RISK_LOC_ST_CD COLLATE Latin1_General_CI_AI
            END LocationState ,
            REPLICATE(' ', 20) LocationZip ,
            REPLICATE(' ', 30) LocationCounty ,
            CASE WHEN mpd.ASSRD_CTRY = 'UNITED STATES OF AMERICA' THEN 'US'
                 WHEN mpd.ASSRD_CTRY = 'CANADA' THEN 'CA'
            END + REPLICATE(' ', 78) LocationCountry ,
            'INSURED' + REPLICATE(' ', 23) LocationType ,
            REPLICATE(' ', 30) NatureOfBusiness ,
            'ACTIVE' + REPLICATE(' ', 24) LocationStatus ,
			--*********************************************************************************************
            --INC001954: CHG0032171  Wrap the length expression with a NULLIF to handle cases where '/' is absent in Policy Numbers
			--**********************************************************************************************
            --REPLACE(LEFT(mpd.PLCY_NBR, CHARINDEX('/', mpd.PLCY_NBR, 1) - 1),
            --        '-', '-') + REPLICATE(' ',
            --                              30 - LEN(REPLACE(LEFT(mpd.PLCY_NBR,
            --                                                  CHARINDEX('/',
            --                                                  mpd.PLCY_NBR, 1)
            --                                                  - 1), '-', '-'))) AS LocationCode ,
			LEFT(mpd.PLCY_NBR, ISNULL(NULLIF(CHARINDEX('/', mpd.PLCY_NBR, 1), 0) - 1, LEN(mpd.PLCY_NBR)))
			--LocationCode always 30 Chars - logic similr to PolicyNumber except number of chars are 30 here 
				+ REPLICATE(' ', 30 - LEN(LEFT(mpd.PLCY_NBR, ISNULL(NULLIF(CHARINDEX('/', mpd.PLCY_NBR, 1), 0) - 1, LEN(mpd.PLCY_NBR))))) AS LocationCode,
            REPLICATE(' ', 14) LocationPhone ,
            REPLICATE(' ', 10) LocationFax ,
            REPLICATE(' ', 10) FEINCode ,
            REPLICATE(' ', 60) FEINDescription ,
            REPLICATE(' ', 6) SICCode ,
            REPLICATE(' ', 30) SICDescription ,
            REPLICATE(' ', 6) NAICSCode ,
            REPLICATE(' ', 30) NAICSDescription ,
            REPLICATE(' ', 1) MonthlyReport ,
			-- LocationLineOfBusiness
            CASE WHEN mapDragon.LocationLineOfBusiness IS NULL
                 THEN REPLICATE(' ', 3)
                 ELSE mapDragon.LocationLineOfBusiness
            END LocationLineOfBusiness ,
            REPLICATE(' ', 3) LocationLineOfBusiness2 ,
            REPLICATE(' ', 3) LocationLineOfBusiness3 ,
            REPLICATE(' ', 10) LocationEffectiveDate ,
            REPLICATE(' ', 10) LocationExpirationDate ,
            REPLICATE(' ', 30) LocationSourceCode ,
/*

1.  If the carrier number is Darwin National Assurance (AWA02) and Line of Business is equal to Auto Liability, then use 
Location Program Number 029084 and 
ContractNumber of 797955 

2.  If the carrier number is Darwin National Assurance (AWA02) and Line of Business is equal to General Liability, then use 
Location Program Number 029085 and 
ContractNumber of 797954 

3.  For all other carriers, use Location Program Number: 
       a. Workers' Compensation (includes DBA/FVWC): '029005' 
       b. Auto Liability: '029083' 
       c. General Liability: '029040' 
	  
	   029005: Contract 799985 
029083: Contract 797956 
029040: Contract 799870

*/
            CASE WHEN mpd.INSRD_CD = 'DNA'
                 THEN CASE WHEN PLCY_LOB_NAME IN ( 'Primary Auto Liability' )
                           THEN '029084'
                           WHEN PLCY_LOB_NAME IN ( 'Primary General Liability' )
                           THEN '029085'
                           ELSE '029005'
                      END
                 ELSE CASE WHEN PLCY_LOB_NAME = 'Primary Auto Liability'
                           THEN '029083'
                           WHEN PLCY_LOB_NAME = 'Primary General Liability'
                           THEN '029040'
                           WHEN PLCY_LOB_NAME IN (
                                'Foreign Voluntary Workers Compensation',
                                'Defense Base Act','Foreign Casualty' ) THEN '029005'
                      END
            END LocationProgramNumber ,
            REPLICATE(' ', 15) LocationAccountGroup ,
            REPLICATE(' ', 5) DataOutsourceCode ,
            REPLICATE(' ', 80) AlternateName ,
            REPLICATE(' ', 80) LocationLocName --,


--plcy_lob_cd,
--PLCY_LOB_NAME,
--PLCY_PROD_DEPT_NAME,
--DIRECT_MSTR_PLCY_OID,COVERAGE,AUDIT_NBR,RISK_LOC_ST_CD,PLCY_SECT_DET,PREMIUMUSD,ASSMD_DIRECT_NAME,
--BROKERAGEUSD,COMMISSIONUSD,AUTH_CLM_PD_USD
    FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs
            INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd ON mpd.BE_ID = rs.DIRECT_MSTR_PLCY_OID
            INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW attp ON attp.MSTR_PLCY_CD = mpd.MSTR_PLCY_CD
            INNER JOIN EDW_PREPROD.dbo.MAP_GROSS_RI grii ON grii.BE_ID = rs.GROSS_RI_OID
                                                            AND grii.END_DATE = '12/31/9999'
            INNER JOIN EDW_PREPROD.dbo.LOOKUP_BROADSPIRE_STATE st ON st.[State Name] = mpd.ASSRD_ST
            LEFT OUTER JOIN EDW_PREPROD.dbo.LOOKUP_BROADSPIRE_COVERAGE_MAPPING mapGenius ON mapGenius.PLCY_PROD_DEPT_CD = mpd.PLCY_PROD_DEPT_CD
                                                              AND mapGenius.PLCY_LOB_CD = mpd.PLCY_LOB_CD
                                                              AND mapGenius.POLICY_SOURCE = 'GENIUS'
            LEFT OUTER JOIN EDW_PREPROD.dbo.LOOKUP_BROADSPIRE_COVERAGE_MAPPING mapDragon ON mapDragon.PLCY_PROD_DEPT_CD = mpd.PLCY_PROD_DEPT_CD
                                                              AND mapDragon.PLCY_LOB_CD = mpd.PLCY_LOB_CD
                                                              AND mapDragon.PrimaryExcess = attp.DR
                                                              AND mapDragon.COVERAGE = rs.COVERAGE
                                                              AND mapDragon.POLICY_SOURCE = 'DRAGON'
    WHERE   PLCY_LOB_NAME IN ( 'Primary Auto Liability',
                               'Primary General Liability',
                               'Foreign Voluntary Workers Compensation',
                               'Defense Base Act',
							   'Foreign Casualty' )
			-- added additional filter 9/1/2016
            AND mpd.PLCY_PROD_DEPT_NAME IN ( 'Defense Base Act',
                                             'Primary Casualty' )
            AND attp.POLICY_SOURCE = 'DRAGON'
            --AND attp.INCEPT__1 >= '07/01/2014'
            
	
--	mpd.PLCY_NBR IN ( '0306-7265/1425984', -- GL
--                              '6000-0142/1450269', -- auto
--                              '0305-1302/1449297', -- fvwc
--                              '0308-3991/1449895' -- dba
--)
            AND grii.GROSS_RI_NAME = 'Gross'
            AND rs.COVERAGE IS NOT NULL
            AND ( ( attp.INCEPT__1 >= DATEADD(DAY, -1,
                                              CONVERT(DATETIME, CONVERT(DATE, GETDATE()))) )
                  OR ( attp.LAST_UPDT_DT >= DATEADD(DAY, -1,
                                                    CONVERT(DATETIME, CONVERT(DATE, GETDATE()))) )
                );
--			AND attp.PLCY_NBR LIKE '0305-2739%'



