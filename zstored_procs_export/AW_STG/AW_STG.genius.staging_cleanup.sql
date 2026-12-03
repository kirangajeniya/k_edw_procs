-- Database: AW_STG
-- Schema: genius
-- Procedure: staging_cleanup


CREATE PROC genius.staging_cleanup
AS
BEGin 
SET  NOCOUNT ON 
-- branch switch 2010-11-26 BErmuda trade Credit > Bermuda

UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'BERMUDA'
WHERE   MAMABN = 'BERMUDTC'

UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MeMABN = 'BERMUDA'
WHERE   MeMABN = 'BERMUDTC'

UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'BERMUDA'
WHERE   E0MABN = 'BERMUDTC'

DELETE  FROM AW_STG.GENIUS.ZPKPDF00_Product
WHERE   KPPRCO IN ( 'AWRIP', 'AWRIX', 'AWRIXQ', 'AWRIPQ', 'RISUR', 'AWARP',
                    'AWARX' )

DELETE  FROM AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
WHERE   MEPRCO IN ( 'AWRIP', 'AWRIX', 'AWRIXQ', 'AWRIPQ', 'RISUR', 'AWARP',
                    'AWARX' )
        OR MEMANU = '506953' ;

DELETE  FROM AW_STG.GENIUS.ZUMADF00_Master
WHERE   MAMAPC IN ( 'AWRIP', 'AWRIX', 'AWRIXQ', 'AWRIPQ', 'RISUR', 'AWARP',
                    'AWARX' )
        OR MAMANU = '506953' ;

DELETE  FROM AW_STG.GENIUS.ZUSKDF00_Section
WHERE   ( SKSEPD IN ( 'AWRIP', 'AWRIX', 'AWRIXQ', 'AWRIPQ', 'RISUR', 'AWARP',
                      'AWARX' ) )
        OR ( SKMANU = '506953' ) ;

DELETE  FROM AW_STG.GENIUS.ZUENDF00_SectionDetEndorsement
WHERE   ENPRCO IN ( 'AWRIP', 'AWRIX', 'AWRIXQ', 'AWRIPQ', 'RISUR', 'AWARP',
                    'AWARX' )
        OR ENMANU = '506953' ;

DELETE  FROM AW_STG.GENIUS.ZUCEDF00_CoverageEndorsement
WHERE   CEPRCO IN ( 'AWRIP', 'AWRIX', 'AWRIXQ', 'AWRIPQ', 'RISUR', 'AWARP',
                    'AWARX' )
        OR CEMANU = '506953' ;

DELETE  FROM AW_STG.GENIUS.ZURIDF00_RIAttachment
WHERE   RIMANU NOT IN ( SELECT DISTINCT
                                MEMANU
                        FROM    AW_STG.GENIUS.ZUMEDF00_MasterEndorsement )

DELETE  FROM AW_STG.GENIUS.ZUGSDF00_ParticipationGroup
WHERE   GSPRCO IN ( 'AWRIP', 'AWRIX', 'AWRIXQ', 'AWRIPQ', 'RISUR', 'AWARP',
                    'AWARX' )
        OR GSMANU = '506953' ;

DELETE  FROM AW_STG.GENIUS.ZUGPDF00_ParticipationGroupVers
WHERE   GPGSGN NOT IN ( SELECT DISTINCT
                                GSGSGN
                        FROM    AW_STG.GENIUS.ZUGSDF00_ParticipationGroup ) ;

DELETE  FROM AW_STG.GENIUS.ZUSPDF00_Participation
WHERE   SPGSGN NOT IN ( SELECT DISTINCT
                                GSGSGN
                        FROM    AW_STG.GENIUS.ZUGSDF00_ParticipationGroup ) ;

-- *** Stats Files
DELETE  FROM AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
WHERE   E0PRCO IN ( 'AWRIP', 'AWRIX', 'AWRIXQ', 'AWRIPQ', 'RISUR', 'AWARP',
                    'AWARX' )
        OR E0MANU = '506953' ;

DELETE  FROM AW_STG.GENIUS.ZSE2DF00_StatisticsSection
WHERE   E2PRCO IN ( 'AWRIP', 'AWRIX', 'AWRIXQ', 'AWRIPQ', 'RISUR', 'AWARP',
                    'AWARX' )
        OR E2MANU = '506953' ;


DELETE  FROM AW_STG.GENIUS.ZSE5DF00_StatisticsPosting
WHERE   E5PRCO IN ( 'AWRIP', 'AWRIX', 'AWRIXQ', 'AWRIPQ', 'RISUR', 'AWARP',
                    'AWARX' )
        OR E5MANU = '506953' ;

-- Added on May162006 by Mehul Shah since Productcode is left blank in many cases
DELETE  FROM AW_STG.GENIUS.ZSE5DF00_StatisticsPosting
WHERE   ( E5MANU <> ''
          AND E5MANU + E5MASE NOT IN (
          SELECT    MEMANU + MEMASE
          FROM      AW_STG.GENIUS.ZUMEDF00_MasterEndorsement )
        )  




DELETE  FROM AW_STG.GENIUS.ZSM4DF00_StatisticsPostingAmount
WHERE   ( M4MINB NOT IN ( SELECT    E5MINB
                          FROM      AW_STG.GENIUS.ZSE5DF00_StatisticsPosting ) )

-- Added on May162006 by Mehul Shah  since Kalido Date is loaded till 2020
UPDATE  AW_STG.GENIUS.ZSE5DF00_StatisticsPosting
SET     E5FGTD = '1201212'
WHERE   SUBSTRING(CONVERT(VARCHAR(9), E5FGTD), 2, 2) >= 20

-- Added on May302006 by Mehul Shah for Coverage dates (Bound date)

UPDATE  AW_STG.GENIUS.ZUMZDF00
SET     mzedd2 = '1201212'
WHERE   SUBSTRING(CONVERT(VARCHAR(9), mzedd2), 2, 2) >= 20
        AND LEN(mzedd2) = 7


DELETE  FROM AW_STG.GENIUS.ZSE3DF00_StatisticsAmount
WHERE   E3E0CD NOT IN ( SELECT DISTINCT
                                E0E0CD
                        FROM    AW_STG.GENIUS.ZSE0DF00_StatisticsHeader )

-- *** AccountedToDate Errors
UPDATE  AW_STG.GENIUS.ZSE1DF00_StatisticsHeaderAC
SET     E1E1D2 = E1E1D1
WHERE   ( E1E1D2 = 0 )

--------------- Claims Cleanup ----------------------------------------------------

DELETE  FROM AW_STG.GENIUS.ZKFADF00_ClaimMaster
WHERE   FAK701 IN ( 'AWRIP', 'AWRIX', 'AWRIXQ', 'AWRIPQ', 'RISUR', 'AWARP',
                    'AWARX' )

DELETE  FROM AW_STG.GENIUS.ZKFBDF00_ClaimSection
WHERE   FBK910 IN ( 'AWRIP', 'AWRIX', 'AWRIXQ', 'AWRIPQ', 'RISUR', 'AWARP',
                    'AWARX' )


DELETE  FROM AW_STG.GENIUS.ZKG0DF00_ClaimTransHeader
WHERE   G0FANO NOT IN ( SELECT DISTINCT
                                FAFANO
                        FROM    AW_STG.GENIUS.ZKFADF00_ClaimMaster )


DELETE  FROM AW_STG.GENIUS.ZKG3DF00_ClaimTransAmount
WHERE   G3FANO NOT IN ( SELECT DISTINCT
                                FAFANO
                        FROM    AW_STG.GENIUS.ZKFADF00_ClaimMaster )

DELETE  FROM AW_STG.GENIUS.ZKS1DF00_ClaimFinaliseReopenLog
WHERE   S1FANO NOT IN ( SELECT DISTINCT
                                FAFANO
                        FROM    AW_STG.GENIUS.ZKFADF00_ClaimMaster )


DELETE  FROM AW_STG.GENIUS.ZKT7DF00_ClaimAuthEntries
WHERE   T7FANO NOT IN ( SELECT DISTINCT
                                FAFANO
                        FROM    AW_STG.GENIUS.ZKFADF00_ClaimMaster )

-- clean up company cdetails table
DELETE  FROM AW_STG.GENIUS.ZNNCDF00_CompanyDetail
WHERE   ncnacd = 'AACH0001'
        AND NCEDSQ = '0'

DELETE  FROM AW_STG.GENIUS.ZNNCDF00_CompanyDetail
WHERE   ncnacd = 'AETN0002'
        AND NCEDSQ = '0'

DELETE  FROM AW_STG.GENIUS.ZNNCDF00_CompanyDetail
WHERE   ncnacd = 'GLEN0001'
        AND NCEDSQ = '0'

DELETE  FROM AW_STG.GENIUS.ZNNCDF00_CompanyDetail
WHERE   ncnacd = 'MILL0004'
        AND NCNQSQ = '001'

UPDATE  AW_STG.GENIUS.ZNNCDF00_CompanyDetail
SET     NCNQSQ = '001'
WHERE   ncnacd = 'MILL0004'
        AND NCNQSQ = '002'


DELETE  FROM AW_STG.GENIUS.ZNNCDF00_CompanyDetail
WHERE   ncnacd = 'OXYG0001'
        AND NCNQSQ = '001'

UPDATE  AW_STG.GENIUS.ZNNCDF00_CompanyDetail
SET     NCNQSQ = '001'
WHERE   ncnacd = 'OXYG0001'
        AND NCNQSQ = '002'

DELETE  FROM AW_STG.GENIUS.ZNNCDF00_CompanyDetail
WHERE   ncnacd = 'SIST0002'
        AND NCNQSQ = '001'

UPDATE  AW_STG.GENIUS.ZNNCDF00_CompanyDetail
SET     NCNQSQ = '001'
WHERE   ncnacd = 'SIST0002'
        AND NCNQSQ = '002'




-- earnings fix on one policy U002950989/001 which has ceded premiums earning out until 2025 (incorrectly)

UPDATE  AW_STG.GENIUS.ZSE1DF00_StatisticsHeaderAC
SET     E1E1D2 = '1050825'
WHERE   e1e0cd = '223013'




----------------update edw_preprod.dbo.TDS_DIRECT_UNDERWRITING
----------------set ACCOUNTED_TO_DAY='K24384'
----------------WHERE     (STATSHEADERSEQ = '223013')

----------------update edw_preprod.whsusr.RS_DIRECT_UNDERWRITING
----------------set ACCOUNTED_TO_DAY__OID='K24384'
----------------WHERE     (STATSHEADERSEQ = '223013')



-- July 2nd
-- Tom Quinn
-- fix ceded transaction for U002950989/001 (Crowe)
-- ceded premium accounted to date being 2025 - should be 2005
UPDATE  AW_STG.GENIUS.ZSE1DF00_StatisticsHeaderAC
SET     E1E1D2 = '1050825'
WHERE   e1e0cd = '223013'

-- June 29 2008
-- Tom Quinn
-- US Brokerage/Specialty chnanges
-- June-27-2008 %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
-- Tom Quinn
-- added code to change "special case" policy C009837/001
-- so the accounted from date for earnings purposes 
-- would change from 01-Jun-2008 to 01-Jun-2009
-- audit numbers 1021538 and 1021541
--  ZSE1.E1E1D1
UPDATE  AW_STG.GENIUS.ZSE1DF00_StatisticsHeaderAC
SET     E1E1D1 = 1090601
WHERE   ( E1E0CD = 268434 )
        OR ( E1E0CD = 268435 )

-- Remove old additional details records from ZNN8
-- Tom Quinn 22-JUN-2008


-- update the dupes with anything less than the start date
UPDATE  AW_STG.GENIUS.ZNN8DF00_AdditionalDetails
SET     n8nacd = 'DELETE'
FROM    AW_STG.GENIUS.ZNN8DF00_AdditionalDetails znn8
        INNER JOIN EDW_Staging.dbo.map_znn8_dupes ON znn8.N8NACD = EDW_Staging.dbo.map_znn8_dupes.N8NACD
                                                     AND znn8.N8NUCD = EDW_Staging.dbo.map_znn8_dupes.N8NUCD
                                                     AND znn8.N8AT02 <> EDW_Staging.dbo.map_znn8_dupes.N8AT02

-- delete those dupes
DELETE  FROM AW_STG.GENIUS.ZNN8DF00_AdditionalDetails
WHERE   n8nacd = 'DELETE'

-- 07 FEB 2007

/* Set bermuda policy C000470/006 to have HQ and risk location states of MICHIGAN
after it was moved to US insurer
*/
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     mamaa1 = 'NAMER' ,
        MAMAA2 = 'USA' ,
        MAMAA3 = 'MI'
WHERE   maporf IN ( 'C000470/006' )

UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     memaa1 = 'NAMER' ,
        MeMAA2 = 'USA' ,
        MeMAA3 = 'MI'
WHERE   meporf IN ( 'C000470/006' )

UPDATE  AW_STG.GENIUS.ZUSFDF00_SectionDetail
SET     sfa3cd = 'MI'
FROM    AW_STG.GENIUS.ZUSFDF00_SectionDetail
        INNER JOIN AW_STG.GENIUS.ZUMEDF00_MasterEndorsement ON ZUSFDF00_SectionDetail.sfMANU = ZUMEDF00_MasterEndorsement.MEMANU
                                                              AND ZUSFDF00_SectionDetail.sfMASE = ZUMEDF00_MasterEndorsement.MEMASE
WHERE   ( ZUMEDF00_MasterEndorsement.MEPORF IN ( 'C000470/006' ) )

UPDATE  AW_STG.GENIUS.ZUENDF00_SectionDetEndorsement
SET     ena3cd = 'MI'
FROM    AW_STG.GENIUS.ZUENDF00_SectionDetEndorsement
        INNER JOIN AW_STG.GENIUS.ZUMEDF00_MasterEndorsement ON ZUENDF00_SectionDetEndorsement.ENMANU = ZUMEDF00_MasterEndorsement.MEMANU
                                                              AND ZUENDF00_SectionDetEndorsement.ENMASE = ZUMEDF00_MasterEndorsement.MEMASE
WHERE   ( ZUMEDF00_MasterEndorsement.MEPORF IN ( 'C000470/006' ) )

-- set policy to be 171 rather than 194
-- C008636/001 needs to be 171 or 45418220 
/*
Karen, as per our discussion the captioned policy is written as an auto policy for NY AWAC.  We will manually move this policy out of 194 and code into 171.

Tom, can you also change this in EDW?  We should have no premiums for NY auto in AWAC US.  The premium total is 5,950.00 and earned premium is 357.65.

*/
UPDATE  AW_STG.GENIUS.ZSE2DF00_StatisticsSection
SET     E2CVN3 = '171'
FROM    AW_STG.GENIUS.ZUMADF00_Master
        INNER JOIN AW_STG.GENIUS.ZSE2DF00_StatisticsSection ON ZUMADF00_Master.MAMANU = ZSE2DF00_StatisticsSection.E2MANU
                                                              AND ZUMADF00_Master.MAMASE = ZSE2DF00_StatisticsSection.E2MASE
WHERE   ( ZUMADF00_Master.MAPORF = 'C008636/001' )



-- 05-Feb-2008
/* Set 3 US Policies which are Occurrence Reported to Be Occurence OCC
Policies are  ('C007655/002', 'C008617/001', 'U003262722/002')
*/
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMNCD = 'OCC'
WHERE   maporf IN ( 'C007655/002', 'C008617/001', 'U003262722/002' )
        AND MAMNCD = 'OCR'

UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMNCD = 'OCC'
WHERE   meporf IN ( 'C007655/002', 'C008617/001', 'U003262722/002' )
        AND MEMNCD = 'OCR'


-- see bottom of file for us branch fixes on 09-Sep-2007
-- Tom Quinn 09-Sep-2007
-- WO 16452
-- revise two policies so their policy coverage type is correct
/*
C000004 currently shows Policy Type = Occurrence. It should be Occurrence Reported OCR
C000950 currently shows Policy Type = Occurrence. It should be Claims Made CM

select * from ZUMADF00_Master ZUMA
inner join ZHMNDF00_MasterMinorType ZHMN on ZUMA.MAMNCD = ZHMN.MNMNCD
where maporf in ( 'C000004' , 'C000950' )
*/

-- Added November 22, 2007 for deleted ZUCO section detail
DELETE  AW_STG.GENIUS.zse5df00_statisticsposting
WHERE   e5manu = '529812'
        AND e5mase = '001'
        AND e5sdsq = '002'
-- ENDS



UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMNCD = 'OCR'
WHERE   maporf IN ( 'C000004' )

UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMNCD = 'CM'
WHERE   maporf IN ( 'C000950' )

UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMNCD = 'OCR'
WHERE   meporf IN ( 'C000004' )

UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMNCD = 'CM'
WHERE   meporf IN ( 'C000950' )

-- ****** WO16452 ENDS

-- Added November 22 2007 - US Casualty Conversion Policies should be CM not Occurrence
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMNCD = 'CM'
WHERE   MAMANU = '015996'
        AND MAMASE = '001' ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMNCD = 'CM'
WHERE   MAMANU = '010326'
        AND MAMASE = '001' ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMNCD = 'CM'
WHERE   MAMANU = '014631'
        AND MAMASE = '001' ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMNCD = 'CM'
WHERE   MAMANU = '014632'
        AND MAMASE = '001' ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMNCD = 'CM'
WHERE   MAMANU = '015463'
        AND MAMASE = '001' ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMNCD = 'CM'
WHERE   MAMANU = '010328'
        AND MAMASE = '001' ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMNCD = 'CM'
WHERE   MAMANU = '010329'
        AND MAMASE = '001' ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMNCD = 'CM'
WHERE   MAMANU = '010330'
        AND MAMASE = '001' ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMNCD = 'CM'
WHERE   MAMANU = '010331'
        AND MAMASE = '001' ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMNCD = 'CM'
WHERE   MAMANU = '015806'
        AND MAMASE = '001' ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMNCD = 'CM'
WHERE   MAMANU = '015502'
        AND MAMASE = '001' ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMNCD = 'CM'
WHERE   MAMANU = '015428'
        AND MAMASE = '001' ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMNCD = 'CM'
WHERE   MAMANU = '016004'
        AND MAMASE = '001' ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMNCD = 'CM'
WHERE   MAMANU = '016005'
        AND MAMASE = '001' ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMNCD = 'CM'
WHERE   MAMANU = '016006'
        AND MAMASE = '001' ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMNCD = 'CM'
WHERE   MAMANU = '010336'
        AND MAMASE = '001' ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMNCD = 'CM'
WHERE   MAMANU = '010264'
        AND MAMASE = '001' ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMNCD = 'CM'
WHERE   MAMANU = '010888'
        AND MAMASE = '001' ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMNCD = 'CM'
WHERE   MAMANU = '010889'
        AND MAMASE = '001' ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMNCD = 'CM'
WHERE   MAMANU = '010336'
        AND MAMASE = '002' ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMNCD = 'CM'
WHERE   MAMANU = '010266'
        AND MAMASE = '001' ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMNCD = 'CM'
WHERE   MAMANU = '010890'
        AND MAMASE = '001' ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMNCD = 'CM'
WHERE   MAMANU = '010891'
        AND MAMASE = '001' ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMNCD = 'CM'
WHERE   MAMANU = '010267'
        AND MAMASE = '001' ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMNCD = 'CM'
WHERE   MAMANU = '010268'
        AND MAMASE = '001' ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMNCD = 'CM'
WHERE   MAMANU = '010269'
        AND MAMASE = '001' ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMNCD = 'CM'
WHERE   MAMANU = '010270'
        AND MAMASE = '001' ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMNCD = 'CM'
WHERE   MAMANU = '010892'
        AND MAMASE = '001' ;
-- now ZUME
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMNCD = 'CM'
WHERE   MEMANU = '015996'
        AND MEMASE = '001' ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMNCD = 'CM'
WHERE   MEMANU = '010326'
        AND MEMASE = '001' ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMNCD = 'CM'
WHERE   MEMANU = '014631'
        AND MEMASE = '001' ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMNCD = 'CM'
WHERE   MEMANU = '014632'
        AND MEMASE = '001' ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMNCD = 'CM'
WHERE   MEMANU = '015463'
        AND MEMASE = '001' ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMNCD = 'CM'
WHERE   MEMANU = '010328'
        AND MEMASE = '001' ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMNCD = 'CM'
WHERE   MEMANU = '010329'
        AND MEMASE = '001' ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMNCD = 'CM'
WHERE   MEMANU = '010330'
        AND MEMASE = '001' ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMNCD = 'CM'
WHERE   MEMANU = '010331'
        AND MEMASE = '001' ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMNCD = 'CM'
WHERE   MEMANU = '015806'
        AND MEMASE = '001' ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMNCD = 'CM'
WHERE   MEMANU = '015502'
        AND MEMASE = '001' ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMNCD = 'CM'
WHERE   MEMANU = '015428'
        AND MEMASE = '001' ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMNCD = 'CM'
WHERE   MEMANU = '016004'
        AND MEMASE = '001' ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMNCD = 'CM'
WHERE   MEMANU = '016005'
        AND MEMASE = '001' ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMNCD = 'CM'
WHERE   MEMANU = '016006'
        AND MEMASE = '001' ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMNCD = 'CM'
WHERE   MEMANU = '010336'
        AND MEMASE = '001' ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMNCD = 'CM'
WHERE   MEMANU = '010264'
        AND MEMASE = '001' ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMNCD = 'CM'
WHERE   MEMANU = '010888'
        AND MEMASE = '001' ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMNCD = 'CM'
WHERE   MEMANU = '010889'
        AND MEMASE = '001' ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMNCD = 'CM'
WHERE   MEMANU = '010336'
        AND MEMASE = '002' ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMNCD = 'CM'
WHERE   MEMANU = '010266'
        AND MEMASE = '001' ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMNCD = 'CM'
WHERE   MEMANU = '010890'
        AND MEMASE = '001' ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMNCD = 'CM'
WHERE   MEMANU = '010891'
        AND MEMASE = '001' ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMNCD = 'CM'
WHERE   MEMANU = '010267'
        AND MEMASE = '001' ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMNCD = 'CM'
WHERE   MEMANU = '010268'
        AND MEMASE = '001' ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMNCD = 'CM'
WHERE   MEMANU = '010269'
        AND MEMASE = '001' ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMNCD = 'CM'
WHERE   MEMANU = '010270'
        AND MEMASE = '001' ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMNCD = 'CM'
WHERE   MEMANU = '010892'
        AND MEMASE = '001' ;


-- ENDS - US Casualty Conversion Policies should be CM not Occurrence


-- delete US Duplicate Claims from Source
DELETE  FROM AW_STG.GENIUS.ZKFADF00_ClaimMaster
WHERE   FAFANO IN ( SELECT  FANO
                    FROM    EDW_STAGING.dbo.MAP_US_CLM_DUPLICATE_MASTER )

DELETE  FROM AW_STG.GENIUS.ZKFBDF00_ClaimSection
WHERE   FBFANO IN ( SELECT  fano
                    FROM    edw_staging.dbo.MAP_US_CLM_DUPLICATE_MASTER )


-- Update ZSE1 to Fix US conversion records where the Accounted To Date is 0, as this affects earnings calculations
-- Created on: 09-Mar-2007
-- Created by: Tom Quinn
UPDATE  AW_STG.GENIUS.ZSE1DF00_StatisticsHeaderAC
SET     E1E1D2 = ZUME.MEEKDT
FROM    AW_STG.GENIUS.ZSE1DF00_StatisticsHeaderAC ZSE1
        INNER JOIN AW_STG.GENIUS.ZSE0DF00_StatisticsHeader ZSE0 ON ZSE1.E1E0CD = ZSE0.E0E0CD
        INNER JOIN AW_STG.GENIUS.ZUMEDF00_MasterEndorsement ZUME ON ZSE0.E0MANU = ZUME.MEMANU
                                                              AND ZSE0.E0MASE = ZUME.MEMASE
                                                              AND ZSE0.E0MAEO = ZUME.MEEDNO
WHERE   ( ZSE1.E1E1D2 = 0 )

-- Update ZSE4 to Fix US conversion records where the RI Section is blank
-- Reason - as this affects attaching transactions at the correct level
-- Created on: 09-Mar-2007
-- Created by: Tom Quinn
UPDATE  AW_STG.GENIUS.ZSE4DF00_StatisticsRI
SET     E4RISS = ZUSK.SKRKRS
FROM    AW_STG.GENIUS.ZSE4DF00_StatisticsRI ZSE4
        INNER JOIN AW_STG.GENIUS.ZUSKDF00_Section ZUSK ON ZSE4.E4RIMN = ZUSK.SKMANU
                                                          AND ZSE4.E4RIMS = ZUSK.SKMASE
WHERE   ( ZSE4.E4RISS = '' )



-- US Property Fix
UPDATE  S2
SET     S2.ENC2CD = S1.ENC2CD
FROM    ( SELECT    *
          FROM      AW_STG.GENIUS.ZUENDF00_SectionDetEndorsement
          WHERE     ENSFMT = 'POL'
        ) S1
        INNER JOIN AW_STG.GENIUS.ZUENDF00_SectionDetEndorsement S2 ON S1.ENMANU = S2.ENMANU
                                                              AND S1.ENMASE = S2.ENMASE
WHERE   S2.ENC2CD = ''

UPDATE  S2a
SET     S2a.SFC2CD = S1a.SFC2CD
FROM    ( SELECT    *
          FROM      AW_STG.GENIUS.ZUSFDF00_SectionDetail
          WHERE     SFSFMT = 'POL'
        ) S1a
        INNER JOIN AW_STG.GENIUS.ZUSFDF00_SectionDetail S2a ON S1a.SFMANU = S2a.SFMANU
                                                              AND S1a.SFMASE = S2a.SFMASE
WHERE   S2a.SFC2CD = ''

-- Update US Property LOB Code
UPDATE  S2
SET     S2.ENC2CD = S1.ENC2CD
FROM    ( SELECT    *
          FROM      AW_STG.GENIUS.ZUENDF00_SectionDetEndorsement
          WHERE     ENSFMT = 'POL'
        ) S1
        INNER JOIN AW_STG.GENIUS.ZUENDF00_SectionDetEndorsement S2 ON S1.ENMANU = S2.ENMANU
                                                              AND S1.ENMASE = S2.ENMASE
WHERE   S2.ENC2CD = ''



-- update bad coverage endorsement end date 25-Jan-2007
UPDATE  AW_STG.GENIUS.ZUCEDF00_CoverageEndorsement
SET     ceendt = '1060901'
WHERE   cemanu = '516984'
        AND cemase = '001'
        AND cerkrs = '03'
        AND cesdsq = '001'
        AND cecvsq = '007'
        AND ceedno = '000'
        AND cectco = 'TIV'

-- catch any others
UPDATE  AW_STG.GENIUS.ZUCEDF00_CoverageEndorsement
SET     ceendt = '1' + CONVERT(VARCHAR(2), RIGHT(YEAR(GETDATE()), 2))
        + CASE WHEN LEN(MONTH(GETDATE())) < 2
               THEN '0' + CONVERT(VARCHAR(2), MONTH(GETDATE()))
               ELSE CONVERT(VARCHAR(2), MONTH(GETDATE()))
          END + CASE WHEN LEN(DAY(GETDATE())) < 2
                     THEN '0' + CONVERT(VARCHAR(2), DAY(GETDATE()))
                     ELSE CONVERT(VARCHAR(2), DAY(GETDATE()))
                END
WHERE   ceendt = 0

-- UPDATE Bad Claims Data
UPDATE  AW_STG.GENIUS.ZKFADF00_ClaimMaster
SET     FAFALS = FAFADU
WHERE   FAFALS = '0'

UPDATE  AW_STG.GENIUS.ZKFADF00_ClaimMaster
SET     FAFADU = FAFALS
WHERE   FAFADU = '0'


UPDATE  AW_STG.GENIUS.ZKFADF00_ClaimMaster
SET     FAFADT = FAFADL
WHERE   FAFADT = '0'



UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANN'
WHERE   ( MAPORF = 'U000232438/001' ) ;

UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U000415583/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANN'
WHERE   ( MAPORF = 'U000415584/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U000438246/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U001179747/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANA'
WHERE   ( MAPORF = 'U001179748/001A' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANN'
WHERE   ( MAPORF = 'U001179748/001N' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U001179894/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANA'
WHERE   ( MAPORF = 'U001179895/001A' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANN'
WHERE   ( MAPORF = 'U001179895/001N' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANA'
WHERE   ( MAPORF = 'U001179896/001A' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANN'
WHERE   ( MAPORF = 'U001179896/001N' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U001179897/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U001179915/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANN'
WHERE   ( MAPORF = 'U001179916/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANA'
WHERE   ( MAPORF = 'U001179918/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U001179920/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U001179956/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U001179958/001A' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGON'
WHERE   ( MAPORF = 'U001179958/001N' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U001179970/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U001179971/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANA'
WHERE   ( MAPORF = 'U001179972/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U001179976/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U001179978/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U001179979/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U001180287/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANA'
WHERE   ( MAPORF = 'U001180288/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U001180428/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U001180429/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANA'
WHERE   ( MAPORF = 'U001180430/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U001180431/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U001180886/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U001180891/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U001180892/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U001180894/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANN'
WHERE   ( MAPORF = 'U001180927/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U001180957/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANN'
WHERE   ( MAPORF = 'U001181182/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANN'
WHERE   ( MAPORF = 'U001181183/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U001181184/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U001181190/001A' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGON'
WHERE   ( MAPORF = 'U001181190/001N' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U001181196/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U001181198/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U001181216/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANA'
WHERE   ( MAPORF = 'U001181217/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANA'
WHERE   ( MAPORF = 'U001181218/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANA'
WHERE   ( MAPORF = 'U001181219/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANA'
WHERE   ( MAPORF = 'U001181233/001A' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANN'
WHERE   ( MAPORF = 'U001181233/001N' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U001181234/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U001895803/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U001907934/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U001910497/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U001910498/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U001910499/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U001911912/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U001911913/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U001911914/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U001911976/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U001911977/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGON'
WHERE   ( MAPORF = 'U001911978/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U001912283/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U001912286/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANA'
WHERE   ( MAPORF = 'U001912455/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U001915972/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANA'
WHERE   ( MAPORF = 'U001915973/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U001917899/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANN'
WHERE   ( MAPORF = 'U001930300/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANN'
WHERE   ( MAPORF = 'U001930301/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANN'
WHERE   ( MAPORF = 'U001930302/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANN'
WHERE   ( MAPORF = 'U001930303/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGON'
WHERE   ( MAPORF = 'U001938568/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U001943610/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U001945679/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U001971076/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U001971078/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGON'
WHERE   ( MAPORF = 'U001973698/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U001973701/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U001975381/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U001975382/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANA'
WHERE   ( MAPORF = 'U001975704/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U001975705/001A' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGON'
WHERE   ( MAPORF = 'U001975705/001N' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANN'
WHERE   ( MAPORF = 'U001977955/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U001977956/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U001977957/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U001977979/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANN'
WHERE   ( MAPORF = 'U002154116/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U002154831/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANA'
WHERE   ( MAPORF = 'U003255055/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANN'
WHERE   ( MAPORF = 'U003255063/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U003257963/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U003258108/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGON'
WHERE   ( MAPORF = 'U003258231/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U003258263/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U003258469/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANN'
WHERE   ( MAPORF = 'U003258781/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANN'
WHERE   ( MAPORF = 'U003259037/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U004162452/001A' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGON'
WHERE   ( MAPORF = 'U004162452/001N' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANA'
WHERE   ( MAPORF = 'U004162457/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U004162502/001A' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGON'
WHERE   ( MAPORF = 'U004162502/001N' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U004162504/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANN'
WHERE   ( MAPORF = 'U004162509/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANN'
WHERE   ( MAPORF = 'U004162532/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U004162535/001A' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGON'
WHERE   ( MAPORF = 'U004162535/001N' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANN'
WHERE   ( MAPORF = 'U004162615/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U004162618/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U004162642/001A' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGON'
WHERE   ( MAPORF = 'U004162642/001N' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANA'
WHERE   ( MAPORF = 'U004162649/001A' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANN'
WHERE   ( MAPORF = 'U004162649/001N' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U004162792/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U004162794/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANA'
WHERE   ( MAPORF = 'U005086805/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANA'
WHERE   ( MAPORF = 'U005769766/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANA'
WHERE   ( MAPORF = 'U005769767/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANA'
WHERE   ( MAPORF = 'U005769768/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANN'
WHERE   ( MAPORF = 'U005769769/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANA'
WHERE   ( MAPORF = 'U005800561/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANA'
WHERE   ( MAPORF = 'U005800562/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANN'
WHERE   ( MAPORF = 'U005800563/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANA'
WHERE   ( MAPORF = 'U005800564/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANA'
WHERE   ( MAPORF = 'U005805782/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANN'
WHERE   ( MAPORF = 'U005805783/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANA'
WHERE   ( MAPORF = 'U005805784/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANA'
WHERE   ( MAPORF = 'U005805785/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANA'
WHERE   ( MAPORF = 'U005805826/001A' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANN'
WHERE   ( MAPORF = 'U005805826/001N' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANA'
WHERE   ( MAPORF = 'U005805829/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANA'
WHERE   ( MAPORF = 'U005806802/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANA'
WHERE   ( MAPORF = 'U005806803/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANA'
WHERE   ( MAPORF = 'U005806804/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANA'
WHERE   ( MAPORF = 'U005810997/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANA'
WHERE   ( MAPORF = 'U005810998/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANA'
WHERE   ( MAPORF = 'U005810999/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANN'
WHERE   ( MAPORF = 'U005811000/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANA'
WHERE   ( MAPORF = 'U005812305/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANN'
WHERE   ( MAPORF = 'U005812306/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANA'
WHERE   ( MAPORF = 'U005812307/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANA'
WHERE   ( MAPORF = 'U005812308/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANA'
WHERE   ( MAPORF = 'U005812314/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANN'
WHERE   ( MAPORF = 'U005812315/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANA'
WHERE   ( MAPORF = 'U005812316/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANA'
WHERE   ( MAPORF = 'U005812317/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANA'
WHERE   ( MAPORF = 'U005812349/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANA'
WHERE   ( MAPORF = 'U005812350/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANN'
WHERE   ( MAPORF = 'U005812351/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANA'
WHERE   ( MAPORF = 'U005812352/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANA'
WHERE   ( MAPORF = 'U005812629/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANA'
WHERE   ( MAPORF = 'U005812630/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANN'
WHERE   ( MAPORF = 'U005812631/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANA'
WHERE   ( MAPORF = 'U005812632/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANA'
WHERE   ( MAPORF = 'U005812926/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANN'
WHERE   ( MAPORF = 'U005812987/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANA'
WHERE   ( MAPORF = 'U005812997/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANA'
WHERE   ( MAPORF = 'U005820390/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANA'
WHERE   ( MAPORF = 'U005820392/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANN'
WHERE   ( MAPORF = 'U005820393/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANA'
WHERE   ( MAPORF = 'U005820394/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANN'
WHERE   ( MAPORF = 'U006148300/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANN'
WHERE   ( MAPORF = 'U006148508/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANN'
WHERE   ( MAPORF = 'U006148657/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANN'
WHERE   ( MAPORF = 'U006148658/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANN'
WHERE   ( MAPORF = 'U006148659/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANA'
WHERE   ( MAPORF = 'U006149476/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANN'
WHERE   ( MAPORF = 'U006149477/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANN'
WHERE   ( MAPORF = 'U006149478/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANN'
WHERE   ( MAPORF = 'U006149479/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANN'
WHERE   ( MAPORF = 'U006149480/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANA'
WHERE   ( MAPORF = 'U006149486/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U006177635/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U006186457/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U006186458/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANA'
WHERE   ( MAPORF = 'U006186599/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U006186835/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANA'
WHERE   ( MAPORF = 'U006186838/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U006188707/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U006188708/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U006214105/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U006214109/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGON'
WHERE   ( MAPORF = 'U006223105/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGON'
WHERE   ( MAPORF = 'U006223105/002' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGON'
WHERE   ( MAPORF = 'U006223109/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANN'
WHERE   ( MAPORF = 'U006223725/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANN'
WHERE   ( MAPORF = 'U006224222/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANN'
WHERE   ( MAPORF = 'U006224223/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U006224225/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U006224226/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U006224501/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U006224502/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGON'
WHERE   ( MAPORF = 'U006224503/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U006224504/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGON'
WHERE   ( MAPORF = 'U006224505/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANN'
WHERE   ( MAPORF = 'U006225106/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANN'
WHERE   ( MAPORF = 'U006225107/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U006293108/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U006293109/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U006293116/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U006293151/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANA'
WHERE   ( MAPORF = 'U006293154/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U006293172/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANN'
WHERE   ( MAPORF = 'U006293175/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANN'
WHERE   ( MAPORF = 'U006293181/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANN'
WHERE   ( MAPORF = 'U006293182/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U006293395/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U006293396/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANN'
WHERE   ( MAPORF = 'U006293404/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U006293476/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U006293492/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U006293493/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U006293494/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U006293530/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U006293605/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U006293899/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANN'
WHERE   ( MAPORF = 'U006294251/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANN'
WHERE   ( MAPORF = 'U006294254/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U006294306/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANN'
WHERE   ( MAPORF = 'U006294308/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANN'
WHERE   ( MAPORF = 'U006294593/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U006294613/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGON'
WHERE   ( MAPORF = 'U006294741/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U006294747/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U006294748/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U006294749/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANA'
WHERE   ( MAPORF = 'U006294756/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U006294757/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U006294759/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U006683382/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U006683383/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U006683570/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U006683571/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANN'
WHERE   ( MAPORF = 'U006683770/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANA'
WHERE   ( MAPORF = 'U006683900/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANN'
WHERE   ( MAPORF = 'U006683902/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U006683905/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U006683907/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGON'
WHERE   ( MAPORF = 'U006683932/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANN'
WHERE   ( MAPORF = 'U006684134/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U006684217/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANN'
WHERE   ( MAPORF = 'U006684268/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGON'
WHERE   ( MAPORF = 'U006684429/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U006684432/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U006684433/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANN'
WHERE   ( MAPORF = 'U006684474/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U006684497/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANA'
WHERE   ( MAPORF = 'U006684498/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U006684504/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007169490/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGON'
WHERE   ( MAPORF = 'U007181427/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007182962/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007182963/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007182964/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007182965/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007182992/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007182993/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGON'
WHERE   ( MAPORF = 'U007182994/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007182995/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007183300/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007183301/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007183302/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007183303/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007183305/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGON'
WHERE   ( MAPORF = 'U007183306/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007183307/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGON'
WHERE   ( MAPORF = 'U007183308/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007183356/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007183357/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007183358/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007183359/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGON'
WHERE   ( MAPORF = 'U007183398/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007183399/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007183400/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGON'
WHERE   ( MAPORF = 'U007183401/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007183476/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007183477/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007183478/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGON'
WHERE   ( MAPORF = 'U007183479/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007183676/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGON'
WHERE   ( MAPORF = 'U007183677/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007183679/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGON'
WHERE   ( MAPORF = 'U007183730/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGON'
WHERE   ( MAPORF = 'U007183731/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGON'
WHERE   ( MAPORF = 'U007183732/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007183733/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007183770/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007183771/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007183772/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007183773/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007183865/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGON'
WHERE   ( MAPORF = 'U007183867/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007183868/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007184009/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007184010/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007184011/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007184012/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007184100/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007184101/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007184102/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007184103/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007184124/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007184125/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007184126/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007184224/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007184225/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007184226/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGON'
WHERE   ( MAPORF = 'U007184227/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007184326/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007184327/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007184328/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007184329/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007184475/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007184476/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007184477/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007184478/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007184538/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007184539/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007184540/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGON'
WHERE   ( MAPORF = 'U007184543/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007184544/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGON'
WHERE   ( MAPORF = 'U007184545/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007184546/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGON'
WHERE   ( MAPORF = 'U007184559/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007184560/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007184561/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGON'
WHERE   ( MAPORF = 'U007184678/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007184680/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007192962/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007567167/001A' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGON'
WHERE   ( MAPORF = 'U007567167/001N' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGON'
WHERE   ( MAPORF = 'U007567192/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANA'
WHERE   ( MAPORF = 'U007567211/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007567212/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'SANFRANA'
WHERE   ( MAPORF = 'U007567213/001' ) ;

UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U000415583/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U000438246/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U001179747/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U001179894/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U001179897/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U001179915/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U001179920/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U001179956/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U001179958/001A' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U001179970/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U001179971/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U001179976/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U001179978/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U001179979/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U001180287/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U001180428/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U001180429/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U001180431/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U001180886/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U001180891/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U001180892/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U001180894/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U001180957/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U001181184/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U001181190/001A' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U001181196/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U001181198/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U001181216/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U001181234/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U001895803/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U001907934/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U001910497/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U001910498/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U001910499/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U001911912/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U001911913/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U001911914/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U001911976/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U001911977/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U001912283/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U001912286/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U001915972/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U001917899/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U001943610/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U001945679/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U001971076/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U001971078/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U001973701/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U001975381/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U001975382/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U001975705/001A' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U001977956/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U001977957/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U001977979/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U002154831/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U003257963/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U003258108/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U003258263/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U003258469/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U004162452/001A' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U004162502/001A' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U004162504/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U004162535/001A' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U004162618/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U004162642/001A' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U004162792/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U004162794/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U006177635/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U006186457/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U006186458/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U006186835/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U006188707/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U006188708/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U006214105/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U006214109/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U006224225/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U006224226/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U006224501/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U006224502/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U006224504/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U006293108/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U006293109/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U006293116/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U006293151/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U006293172/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U006293395/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U006293396/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U006293476/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U006293492/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U006293493/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U006293494/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U006293530/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U006293605/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U006293899/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U006294306/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U006294613/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U006294747/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U006294748/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U006294749/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U006294757/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U006294759/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U006683382/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U006683383/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U006683570/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U006683571/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U006683905/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U006683907/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U006684217/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U006684432/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U006684433/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U006684497/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U006684504/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007169490/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007182962/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007182963/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007182964/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007182965/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007182992/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007182993/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007182995/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007183300/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007183301/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007183302/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007183303/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007183305/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007183307/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007183356/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007183357/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007183358/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007183359/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007183399/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007183400/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007183476/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007183477/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007183478/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007183676/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007183679/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007183733/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007183770/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007183771/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007183772/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007183773/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007183865/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007183868/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007184009/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007184010/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007184011/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007184012/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007184100/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007184101/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007184102/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007184103/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007184124/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007184125/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007184126/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007184224/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007184225/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007184226/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007184326/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007184327/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007184328/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007184329/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007184475/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007184476/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007184477/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007184478/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007184538/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007184539/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007184540/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007184544/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007184546/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007184560/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007184561/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007184680/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007192962/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007567167/001A' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007567212/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGON'
WHERE   ( MEPORF = 'U001179958/001N' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGON'
WHERE   ( MEPORF = 'U001181190/001N' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGON'
WHERE   ( MEPORF = 'U001911978/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGON'
WHERE   ( MEPORF = 'U001938568/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGON'
WHERE   ( MEPORF = 'U001973698/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGON'
WHERE   ( MEPORF = 'U001975705/001N' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGON'
WHERE   ( MEPORF = 'U003258231/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGON'
WHERE   ( MEPORF = 'U004162452/001N' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGON'
WHERE   ( MEPORF = 'U004162502/001N' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGON'
WHERE   ( MEPORF = 'U004162535/001N' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGON'
WHERE   ( MEPORF = 'U004162642/001N' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGON'
WHERE   ( MEPORF = 'U006223105/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGON'
WHERE   ( MEPORF = 'U006223105/002' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGON'
WHERE   ( MEPORF = 'U006223109/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGON'
WHERE   ( MEPORF = 'U006224503/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGON'
WHERE   ( MEPORF = 'U006224505/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGON'
WHERE   ( MEPORF = 'U006294741/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGON'
WHERE   ( MEPORF = 'U006683932/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGON'
WHERE   ( MEPORF = 'U006684429/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGON'
WHERE   ( MEPORF = 'U007181427/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGON'
WHERE   ( MEPORF = 'U007182994/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGON'
WHERE   ( MEPORF = 'U007183306/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGON'
WHERE   ( MEPORF = 'U007183308/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGON'
WHERE   ( MEPORF = 'U007183398/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGON'
WHERE   ( MEPORF = 'U007183401/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGON'
WHERE   ( MEPORF = 'U007183479/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGON'
WHERE   ( MEPORF = 'U007183677/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGON'
WHERE   ( MEPORF = 'U007183730/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGON'
WHERE   ( MEPORF = 'U007183731/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGON'
WHERE   ( MEPORF = 'U007183732/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGON'
WHERE   ( MEPORF = 'U007183867/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGON'
WHERE   ( MEPORF = 'U007184227/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGON'
WHERE   ( MEPORF = 'U007184543/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGON'
WHERE   ( MEPORF = 'U007184545/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGON'
WHERE   ( MEPORF = 'U007184559/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGON'
WHERE   ( MEPORF = 'U007184678/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGON'
WHERE   ( MEPORF = 'U007567167/001N' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGON'
WHERE   ( MEPORF = 'U007567192/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANA'
WHERE   ( MEPORF = 'U001179748/001A' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANA'
WHERE   ( MEPORF = 'U001179895/001A' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANA'
WHERE   ( MEPORF = 'U001179896/001A' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANA'
WHERE   ( MEPORF = 'U001179918/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANA'
WHERE   ( MEPORF = 'U001179972/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANA'
WHERE   ( MEPORF = 'U001180288/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANA'
WHERE   ( MEPORF = 'U001180430/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANA'
WHERE   ( MEPORF = 'U001181217/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANA'
WHERE   ( MEPORF = 'U001181218/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANA'
WHERE   ( MEPORF = 'U001181219/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANA'
WHERE   ( MEPORF = 'U001181233/001A' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANA'
WHERE   ( MEPORF = 'U001912455/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANA'
WHERE   ( MEPORF = 'U001915973/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANA'
WHERE   ( MEPORF = 'U001975704/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANA'
WHERE   ( MEPORF = 'U003255055/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANA'
WHERE   ( MEPORF = 'U004162457/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANA'
WHERE   ( MEPORF = 'U004162649/001A' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANA'
WHERE   ( MEPORF = 'U005086805/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANA'
WHERE   ( MEPORF = 'U005769766/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANA'
WHERE   ( MEPORF = 'U005769767/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANA'
WHERE   ( MEPORF = 'U005769768/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANA'
WHERE   ( MEPORF = 'U005800561/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANA'
WHERE   ( MEPORF = 'U005800562/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANA'
WHERE   ( MEPORF = 'U005800564/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANA'
WHERE   ( MEPORF = 'U005805782/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANA'
WHERE   ( MEPORF = 'U005805784/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANA'
WHERE   ( MEPORF = 'U005805785/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANA'
WHERE   ( MEPORF = 'U005805826/001A' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANA'
WHERE   ( MEPORF = 'U005805829/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANA'
WHERE   ( MEPORF = 'U005806802/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANA'
WHERE   ( MEPORF = 'U005806803/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANA'
WHERE   ( MEPORF = 'U005806804/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANA'
WHERE   ( MEPORF = 'U005810997/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANA'
WHERE   ( MEPORF = 'U005810998/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANA'
WHERE   ( MEPORF = 'U005810999/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANA'
WHERE   ( MEPORF = 'U005812305/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANA'
WHERE   ( MEPORF = 'U005812307/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANA'
WHERE   ( MEPORF = 'U005812308/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANA'
WHERE   ( MEPORF = 'U005812314/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANA'
WHERE   ( MEPORF = 'U005812316/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANA'
WHERE   ( MEPORF = 'U005812317/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANA'
WHERE   ( MEPORF = 'U005812349/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANA'
WHERE   ( MEPORF = 'U005812350/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANA'
WHERE   ( MEPORF = 'U005812352/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANA'
WHERE   ( MEPORF = 'U005812629/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANA'
WHERE   ( MEPORF = 'U005812630/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANA'
WHERE   ( MEPORF = 'U005812632/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANA'
WHERE   ( MEPORF = 'U005812926/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANA'
WHERE   ( MEPORF = 'U005812997/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANA'
WHERE   ( MEPORF = 'U005820390/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANA'
WHERE   ( MEPORF = 'U005820392/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANA'
WHERE   ( MEPORF = 'U005820394/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANA'
WHERE   ( MEPORF = 'U006149476/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANA'
WHERE   ( MEPORF = 'U006149486/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANA'
WHERE   ( MEPORF = 'U006186599/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANA'
WHERE   ( MEPORF = 'U006186838/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANA'
WHERE   ( MEPORF = 'U006293154/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANA'
WHERE   ( MEPORF = 'U006294756/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANA'
WHERE   ( MEPORF = 'U006683900/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANA'
WHERE   ( MEPORF = 'U006684498/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANA'
WHERE   ( MEPORF = 'U007567211/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANA'
WHERE   ( MEPORF = 'U007567213/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANN'
WHERE   ( MEPORF = 'U000232438/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANN'
WHERE   ( MEPORF = 'U000415584/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANN'
WHERE   ( MEPORF = 'U001179748/001N' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANN'
WHERE   ( MEPORF = 'U001179895/001N' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANN'
WHERE   ( MEPORF = 'U001179896/001N' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANN'
WHERE   ( MEPORF = 'U001179916/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANN'
WHERE   ( MEPORF = 'U001180927/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANN'
WHERE   ( MEPORF = 'U001181182/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANN'
WHERE   ( MEPORF = 'U001181183/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANN'
WHERE   ( MEPORF = 'U001181233/001N' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANN'
WHERE   ( MEPORF = 'U001930300/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANN'
WHERE   ( MEPORF = 'U001930301/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANN'
WHERE   ( MEPORF = 'U001930302/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANN'
WHERE   ( MEPORF = 'U001930303/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANN'
WHERE   ( MEPORF = 'U001977955/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANN'
WHERE   ( MEPORF = 'U002154116/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANN'
WHERE   ( MEPORF = 'U003255063/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANN'
WHERE   ( MEPORF = 'U003258781/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANN'
WHERE   ( MEPORF = 'U003259037/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANN'
WHERE   ( MEPORF = 'U004162509/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANN'
WHERE   ( MEPORF = 'U004162532/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANN'
WHERE   ( MEPORF = 'U004162615/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANN'
WHERE   ( MEPORF = 'U004162649/001N' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANN'
WHERE   ( MEPORF = 'U005769769/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANN'
WHERE   ( MEPORF = 'U005800563/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANN'
WHERE   ( MEPORF = 'U005805783/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANN'
WHERE   ( MEPORF = 'U005805826/001N' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANN'
WHERE   ( MEPORF = 'U005811000/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANN'
WHERE   ( MEPORF = 'U005812306/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANN'
WHERE   ( MEPORF = 'U005812315/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANN'
WHERE   ( MEPORF = 'U005812351/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANN'
WHERE   ( MEPORF = 'U005812631/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANN'
WHERE   ( MEPORF = 'U005812987/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANN'
WHERE   ( MEPORF = 'U005820393/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANN'
WHERE   ( MEPORF = 'U006148300/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANN'
WHERE   ( MEPORF = 'U006148508/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANN'
WHERE   ( MEPORF = 'U006148657/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANN'
WHERE   ( MEPORF = 'U006148658/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANN'
WHERE   ( MEPORF = 'U006148659/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANN'
WHERE   ( MEPORF = 'U006149477/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANN'
WHERE   ( MEPORF = 'U006149478/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANN'
WHERE   ( MEPORF = 'U006149479/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANN'
WHERE   ( MEPORF = 'U006149480/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANN'
WHERE   ( MEPORF = 'U006223725/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANN'
WHERE   ( MEPORF = 'U006224222/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANN'
WHERE   ( MEPORF = 'U006224223/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANN'
WHERE   ( MEPORF = 'U006225106/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANN'
WHERE   ( MEPORF = 'U006225107/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANN'
WHERE   ( MEPORF = 'U006293175/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANN'
WHERE   ( MEPORF = 'U006293181/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANN'
WHERE   ( MEPORF = 'U006293182/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANN'
WHERE   ( MEPORF = 'U006293404/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANN'
WHERE   ( MEPORF = 'U006294251/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANN'
WHERE   ( MEPORF = 'U006294254/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANN'
WHERE   ( MEPORF = 'U006294308/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANN'
WHERE   ( MEPORF = 'U006294593/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANN'
WHERE   ( MEPORF = 'U006683770/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANN'
WHERE   ( MEPORF = 'U006683902/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANN'
WHERE   ( MEPORF = 'U006684134/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANN'
WHERE   ( MEPORF = 'U006684268/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'SANFRANN'
WHERE   ( MEPORF = 'U006684474/001' ) ;

UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '010536'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '010618'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '010951'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '010968'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '010973'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '010974'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '010979'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '010984'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '010987'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '010989'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '010990'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '010993'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '010995'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '010996'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '011002'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '011006'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '011007'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '011009'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '011014'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '011019'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '011020'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '011022'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '011030'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '011043'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '011045'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '011050'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '011053'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '011054'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '011061'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '011833'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '011850'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '011857'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '011858'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '011859'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '011862'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '011863'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '011864'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '011865'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '011866'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '011868'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '011871'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '011877'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '011882'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '011891'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '011902'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '011904'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '011906'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '011910'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '011912'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '011913'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '011918'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '011928'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '011929'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '011931'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '012120'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '012815'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '012820'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '012830'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '012842'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '013659'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '013670'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '013673'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '013683'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '013695'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '013698'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '013707'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '013709'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '014881'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '014889'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '014890'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '014897'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '014904'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '014905'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '014907'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '014911'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '014930'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '014931'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '014932'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '014933'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '014935'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '014950'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '014951'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '014952'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '014956'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '014959'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '014976'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '014977'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '014984'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '014987'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '014988'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '014989'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '014990'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '014999'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '015005'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '015014'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '015023'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '015031'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '015032'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '015033'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '015035'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '015037'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '015286'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '015287'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '015295'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '015296'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '015307'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '015309'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '015338'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '015363'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '015364'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '015373'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '015375'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016098'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016103'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016104'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016105'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016106'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016107'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016108'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016110'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016111'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016112'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016113'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016114'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016115'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016117'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016119'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016120'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016121'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016122'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016124'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016125'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016127'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016128'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016129'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016131'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016134'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016138'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016139'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016140'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016141'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016142'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016143'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016145'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016146'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016147'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016148'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016149'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016150'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016151'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016152'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016153'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016154'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016155'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016156'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016157'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016158'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016159'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016161'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016162'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016163'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016164'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016165'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016166'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016167'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016168'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016169'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016170'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016171'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016173'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016175'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016177'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016178'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016180'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016181'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '018268'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '018276'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGON'
WHERE   ( E0MANU = '010986'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGON'
WHERE   ( E0MANU = '011044'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGON'
WHERE   ( E0MANU = '011867'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGON'
WHERE   ( E0MANU = '011889'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGON'
WHERE   ( E0MANU = '011907'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGON'
WHERE   ( E0MANU = '011917'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGON'
WHERE   ( E0MANU = '012824'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGON'
WHERE   ( E0MANU = '013658'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGON'
WHERE   ( E0MANU = '013669'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGON'
WHERE   ( E0MANU = '013682'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGON'
WHERE   ( E0MANU = '013697'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGON'
WHERE   ( E0MANU = '014917'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGON'
WHERE   ( E0MANU = '014917'
          AND E0MASE = '002'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGON'
WHERE   ( E0MANU = '014921'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGON'
WHERE   ( E0MANU = '014934'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGON'
WHERE   ( E0MANU = '014936'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGON'
WHERE   ( E0MANU = '015026'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGON'
WHERE   ( E0MANU = '015314'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGON'
WHERE   ( E0MANU = '015361'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGON'
WHERE   ( E0MANU = '016102'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGON'
WHERE   ( E0MANU = '016109'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGON'
WHERE   ( E0MANU = '016116'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGON'
WHERE   ( E0MANU = '016118'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGON'
WHERE   ( E0MANU = '016123'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGON'
WHERE   ( E0MANU = '016126'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGON'
WHERE   ( E0MANU = '016130'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGON'
WHERE   ( E0MANU = '016132'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGON'
WHERE   ( E0MANU = '016135'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGON'
WHERE   ( E0MANU = '016136'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGON'
WHERE   ( E0MANU = '016137'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGON'
WHERE   ( E0MANU = '016144'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGON'
WHERE   ( E0MANU = '016160'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGON'
WHERE   ( E0MANU = '016172'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGON'
WHERE   ( E0MANU = '016174'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGON'
WHERE   ( E0MANU = '016176'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGON'
WHERE   ( E0MANU = '016179'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGON'
WHERE   ( E0MANU = '018267'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGON'
WHERE   ( E0MANU = '018274'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANA'
WHERE   ( E0MANU = '010953'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANA'
WHERE   ( E0MANU = '010970'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANA'
WHERE   ( E0MANU = '010972'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANA'
WHERE   ( E0MANU = '010978'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANA'
WHERE   ( E0MANU = '010991'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANA'
WHERE   ( E0MANU = '011003'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANA'
WHERE   ( E0MANU = '011008'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANA'
WHERE   ( E0MANU = '011055'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANA'
WHERE   ( E0MANU = '011056'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANA'
WHERE   ( E0MANU = '011057'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANA'
WHERE   ( E0MANU = '011060'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANA'
WHERE   ( E0MANU = '011874'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANA'
WHERE   ( E0MANU = '011878'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANA'
WHERE   ( E0MANU = '011916'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANA'
WHERE   ( E0MANU = '012808'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANA'
WHERE   ( E0MANU = '013665'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANA'
WHERE   ( E0MANU = '013706'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANA'
WHERE   ( E0MANU = '013995'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANA'
WHERE   ( E0MANU = '014729'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANA'
WHERE   ( E0MANU = '014730'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANA'
WHERE   ( E0MANU = '014731'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANA'
WHERE   ( E0MANU = '014733'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANA'
WHERE   ( E0MANU = '014734'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANA'
WHERE   ( E0MANU = '014736'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANA'
WHERE   ( E0MANU = '014737'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANA'
WHERE   ( E0MANU = '014739'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANA'
WHERE   ( E0MANU = '014740'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANA'
WHERE   ( E0MANU = '014742'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANA'
WHERE   ( E0MANU = '014745'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANA'
WHERE   ( E0MANU = '014746'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANA'
WHERE   ( E0MANU = '014747'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANA'
WHERE   ( E0MANU = '014748'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANA'
WHERE   ( E0MANU = '014749'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANA'
WHERE   ( E0MANU = '014750'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANA'
WHERE   ( E0MANU = '014751'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANA'
WHERE   ( E0MANU = '014785'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANA'
WHERE   ( E0MANU = '014787'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANA'
WHERE   ( E0MANU = '014788'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANA'
WHERE   ( E0MANU = '014789'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANA'
WHERE   ( E0MANU = '014791'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANA'
WHERE   ( E0MANU = '014792'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANA'
WHERE   ( E0MANU = '014793'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANA'
WHERE   ( E0MANU = '014794'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANA'
WHERE   ( E0MANU = '014796'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANA'
WHERE   ( E0MANU = '014797'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANA'
WHERE   ( E0MANU = '014798'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANA'
WHERE   ( E0MANU = '014800'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANA'
WHERE   ( E0MANU = '014801'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANA'
WHERE   ( E0MANU = '014808'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANA'
WHERE   ( E0MANU = '014823'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANA'
WHERE   ( E0MANU = '014824'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANA'
WHERE   ( E0MANU = '014826'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANA'
WHERE   ( E0MANU = '014861'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANA'
WHERE   ( E0MANU = '014866'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANA'
WHERE   ( E0MANU = '014896'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANA'
WHERE   ( E0MANU = '014900'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANA'
WHERE   ( E0MANU = '014958'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANA'
WHERE   ( E0MANU = '015034'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANA'
WHERE   ( E0MANU = '015304'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANA'
WHERE   ( E0MANU = '015374'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANA'
WHERE   ( E0MANU = '018275'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANA'
WHERE   ( E0MANU = '018277'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANN'
WHERE   ( E0MANU = '010212'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANN'
WHERE   ( E0MANU = '010537'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANN'
WHERE   ( E0MANU = '010952'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANN'
WHERE   ( E0MANU = '010969'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANN'
WHERE   ( E0MANU = '010971'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANN'
WHERE   ( E0MANU = '010975'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANN'
WHERE   ( E0MANU = '011025'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANN'
WHERE   ( E0MANU = '011041'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANN'
WHERE   ( E0MANU = '011042'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANN'
WHERE   ( E0MANU = '011059'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANN'
WHERE   ( E0MANU = '011884'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANN'
WHERE   ( E0MANU = '011885'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANN'
WHERE   ( E0MANU = '011886'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANN'
WHERE   ( E0MANU = '011887'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANN'
WHERE   ( E0MANU = '011927'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANN'
WHERE   ( E0MANU = '012043'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANN'
WHERE   ( E0MANU = '012810'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANN'
WHERE   ( E0MANU = '012850'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANN'
WHERE   ( E0MANU = '012861'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANN'
WHERE   ( E0MANU = '013678'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANN'
WHERE   ( E0MANU = '013679'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANN'
WHERE   ( E0MANU = '013692'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANN'
WHERE   ( E0MANU = '013705'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANN'
WHERE   ( E0MANU = '014732'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANN'
WHERE   ( E0MANU = '014735'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANN'
WHERE   ( E0MANU = '014738'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANN'
WHERE   ( E0MANU = '014741'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANN'
WHERE   ( E0MANU = '014752'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANN'
WHERE   ( E0MANU = '014786'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANN'
WHERE   ( E0MANU = '014790'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANN'
WHERE   ( E0MANU = '014795'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANN'
WHERE   ( E0MANU = '014799'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANN'
WHERE   ( E0MANU = '014807'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANN'
WHERE   ( E0MANU = '014825'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANN'
WHERE   ( E0MANU = '014849'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANN'
WHERE   ( E0MANU = '014854'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANN'
WHERE   ( E0MANU = '014858'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANN'
WHERE   ( E0MANU = '014859'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANN'
WHERE   ( E0MANU = '014860'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANN'
WHERE   ( E0MANU = '014862'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANN'
WHERE   ( E0MANU = '014863'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANN'
WHERE   ( E0MANU = '014864'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANN'
WHERE   ( E0MANU = '014865'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANN'
WHERE   ( E0MANU = '014926'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANN'
WHERE   ( E0MANU = '014927'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANN'
WHERE   ( E0MANU = '014928'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANN'
WHERE   ( E0MANU = '014938'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANN'
WHERE   ( E0MANU = '014939'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANN'
WHERE   ( E0MANU = '014962'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANN'
WHERE   ( E0MANU = '014963'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANN'
WHERE   ( E0MANU = '014964'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANN'
WHERE   ( E0MANU = '014982'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANN'
WHERE   ( E0MANU = '015006'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANN'
WHERE   ( E0MANU = '015009'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANN'
WHERE   ( E0MANU = '015016'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANN'
WHERE   ( E0MANU = '015020'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANN'
WHERE   ( E0MANU = '015302'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANN'
WHERE   ( E0MANU = '015306'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANN'
WHERE   ( E0MANU = '015330'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANN'
WHERE   ( E0MANU = '015342'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'SANFRANN'
WHERE   ( E0MANU = '015370'
          AND E0MASE = '001'
        ) ;



-- RECODES 
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'NEWYORKA'
WHERE   ( MAPORF = 'U001975705/001A' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'NEWYORKN'
WHERE   ( MAPORF = 'U001975705/001N' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'NEWYORKA'
WHERE   ( MAPORF = 'U006293172/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'NEWYORKA'
WHERE   ( MAPORF = 'U006684497/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMADF00_Master
SET     MAMABN = 'CHICAGOA'
WHERE   ( MAPORF = 'U007192962/001' ) ;

UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'NEWYORKA'
WHERE   ( MEPORF = 'U001975705/001A' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'NEWYORKN'
WHERE   ( MEPORF = 'U001975705/001N' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'NEWYORKA'
WHERE   ( MEPORF = 'U006293172/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'NEWYORKA'
WHERE   ( MEPORF = 'U006684497/001' ) ;
UPDATE  AW_STG.GENIUS.ZUMEDF00_MasterEndorsement
SET     MEMABN = 'CHICAGOA'
WHERE   ( MEPORF = 'U007192962/001' ) ;

UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'NEWYORKN'
WHERE   ( E0MANU = '011917'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'NEWYORKA'
WHERE   ( E0MANU = '011918'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'NEWYORKA'
WHERE   ( E0MANU = '014959'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'NEWYORKA'
WHERE   ( E0MANU = '015373'
          AND E0MASE = '001'
        ) ;
UPDATE  AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
SET     E0MABN = 'CHICAGOA'
WHERE   ( E0MANU = '016181'
          AND E0MASE = '001'
        ) ;



UPDATE  AW_STG.GENIUS.ZUCEDF00_CoverageEndorsement
SET     CECVN1 = '171'
FROM    AW_STG.GENIUS.ZUMADF00_Master
        INNER JOIN AW_STG.GENIUS.ZUSKDF00_Section ON ZUMADF00_Master.MAMANU = ZUSKDF00_Section.SKMANU
                                                     AND AW_STG.GENIUS.ZUMADF00_Master.MAMASE = ZUSKDF00_Section.SKMASE
        INNER JOIN AW_STG.GENIUS.ZUENDF00_SectionDetEndorsement ON ZUSKDF00_Section.SKMANU = ZUENDF00_SectionDetEndorsement.ENMANU
                                                              AND ZUSKDF00_Section.SKMASE = ZUENDF00_SectionDetEndorsement.ENMASE
                                                              AND ZUSKDF00_Section.SKRKRS = ZUENDF00_SectionDetEndorsement.ENRKRS
        INNER JOIN AW_STG.GENIUS.ZUCEDF00_CoverageEndorsement ON ZUENDF00_SectionDetEndorsement.ENMANU = ZUCEDF00_CoverageEndorsement.CEMANU
                                                              AND AW_STG.GENIUS.ZUENDF00_SectionDetEndorsement.ENMASE = ZUCEDF00_CoverageEndorsement.CEMASE
                                                              AND ZUENDF00_SectionDetEndorsement.ENRKRS = ZUCEDF00_CoverageEndorsement.CERKRS
                                                              AND ZUENDF00_SectionDetEndorsement.ENSDSQ = ZUCEDF00_CoverageEndorsement.CESDSQ
        INNER JOIN AW_STG.GENIUS.ZSE2DF00_StatisticsSection ON ZUCEDF00_CoverageEndorsement.CEMANU = ZSE2DF00_StatisticsSection.E2MANU
                                                              AND ZUCEDF00_CoverageEndorsement.CEMASE = ZSE2DF00_StatisticsSection.E2MASE
                                                              AND ZUCEDF00_CoverageEndorsement.CERKRS = ZSE2DF00_StatisticsSection.E2RKRS
                                                              AND ZUCEDF00_CoverageEndorsement.CESDSQ = ZSE2DF00_StatisticsSection.E2SDSQ
WHERE   ( ZUMADF00_Master.MAPORF IN ( 'C007828/001', 'C007829/001',
                                      'C008552/001' ) )

UPDATE  AW_STG.GENIUS.ZSE2DF00_StatisticsSection
SET     E2CVN3 = '171'
FROM    AW_STG.GENIUS.ZUMADF00_Master
        INNER JOIN AW_STG.GENIUS.ZUSKDF00_Section ON ZUMADF00_Master.MAMANU = ZUSKDF00_Section.SKMANU
                                                     AND AW_STG.GENIUS.ZUMADF00_Master.MAMASE = ZUSKDF00_Section.SKMASE
        INNER JOIN AW_STG.GENIUS.ZUENDF00_SectionDetEndorsement ON ZUSKDF00_Section.SKMANU = ZUENDF00_SectionDetEndorsement.ENMANU
                                                              AND AW_STG.GENIUS.ZUSKDF00_Section.SKMASE = ZUENDF00_SectionDetEndorsement.ENMASE
                                                              AND ZUSKDF00_Section.SKRKRS = ZUENDF00_SectionDetEndorsement.ENRKRS
        INNER JOIN AW_STG.GENIUS.ZUCEDF00_CoverageEndorsement ON ZUENDF00_SectionDetEndorsement.ENMANU = ZUCEDF00_CoverageEndorsement.CEMANU
                                                              AND ZUENDF00_SectionDetEndorsement.ENMASE = ZUCEDF00_CoverageEndorsement.CEMASE
                                                              AND ZUENDF00_SectionDetEndorsement.ENRKRS = ZUCEDF00_CoverageEndorsement.CERKRS
                                                              AND ZUENDF00_SectionDetEndorsement.ENSDSQ = ZUCEDF00_CoverageEndorsement.CESDSQ
        INNER JOIN AW_STG.GENIUS.ZSE2DF00_StatisticsSection ON ZUCEDF00_CoverageEndorsement.CEMANU = ZSE2DF00_StatisticsSection.E2MANU
                                                              AND ZUCEDF00_CoverageEndorsement.CEMASE = ZSE2DF00_StatisticsSection.E2MASE
                                                              AND ZUCEDF00_CoverageEndorsement.CERKRS = ZSE2DF00_StatisticsSection.E2RKRS
                                                              AND ZUCEDF00_CoverageEndorsement.CESDSQ = ZSE2DF00_StatisticsSection.E2SDSQ
WHERE   ( ZUMADF00_Master.MAPORF IN ( 'C007828/001', 'C007829/001',
                                      'C008552/001' ) )


-- update zwe9
UPDATE  AW_STG.GENIUS.zwe9df00
SET     E9EDDT_EDW = CONVERT(DATETIME, SUBSTRING(CONVERT(VARCHAR(7), E9EDDT),
                                                 4, 2) + '/'
        + RIGHT(CONVERT(VARCHAR(7), E9EDDT), 2) + '/20'
        + SUBSTRING(CONVERT(VARCHAR(7), E9EDDT), 2, 2)) 

-- 23 dec 2008
-- make sure erroneous entries are removed from stats tables
DELETE  FROM AW_STG.GENIUS.ZSE0DF00_StatisticsHeader
WHERE   e0e0cd > 279209
        AND e0e0cd < 279214 

DELETE  FROM AW_STG.GENIUS.ZSE1DF00_StatisticsHeaderAC
WHERE   e1e0cd > 279209
        AND e1e0cd < 279214 

DELETE  FROM AW_STG.GENIUS.ZSE2DF00_StatisticsSection
WHERE   e2e0cd > 279209
        AND e2e0cd < 279214 

DELETE  FROM AW_STG.GENIUS.ZSE3DF00_StatisticsAmount
WHERE   e3e0cd > 279209
        AND e3e0cd < 279214 

DELETE  FROM AW_STG.GENIUS.ZSE4DF00_StatisticsRI
WHERE   e4e0cd > 279209
        AND e4e0cd < 279214  

-- 31-Dec-2008
-- Fix for US policy with incorrect ASLOB
-- pol nbr C008552/002
-- WO nbr 32759
UPDATE  AW_STG.GENIUS.zse2df00_statisticssection
SET     e2cvn3 = '170'
WHERE   e2manu + e2mase = '538988002'

-- production region fixes
UPDATE  AW_STG.GENIUS.ZNAQDF00_AddressHeader
SET     AQA3CD = 'TX'
FROM    AW_STG.GENIUS.ZNAQDF00_AddressHeader znaq
        INNER JOIN AW_STG.GENIUS.ZNNZDF00_NametoAddress znnz ON znnz.NZADCD = znaq.AQADCD
WHERE   ( NZADFG = '1' )
        AND nznacd IN ( 'JOHN0006' -- should be TX
)

UPDATE  AW_STG.GENIUS.ZNAQDF00_AddressHeader
SET     AQA3CD = 'TX'
FROM    AW_STG.GENIUS.ZNAQDF00_AddressHeader znaq
        INNER JOIN AW_STG.GENIUS.ZNNZDF00_NametoAddress znnz ON znnz.NZADCD = znaq.AQADCD
WHERE   ( NZADFG = '1' )
        AND nznacd IN ( 'BLAI0003' -- should be TX
)

-- Earnings fixes
-- tom quinn
-- jan 22nd 2009
---------------------------------- ****** BEGIN
-- UPDATES START HERE
UPDATE  AW_STG.GENIUS.zumadf00_master
SET     masscd = 'CL' ,
        maekdt = '1090701'
WHERE   maporf = 'C000470/007'

UPDATE  AW_STG.GENIUS.zumedf00_masterendorsement
SET     messcd = 'CL' ,
        meekdt = '1090701'
WHERE   meporf = 'C000470/007'

-- 'C010323/001'
UPDATE  AW_STG.GENIUS.zumadf00_master
SET     maekdt = '1130923'
WHERE   maporf = 'C010323/001'

UPDATE  AW_STG.GENIUS.zumedf00_masterendorsement
SET     meekdt = '1130923'
WHERE   meporf = 'C010323/001'

-- 'ST00254/001'
UPDATE  AW_STG.GENIUS.zumadf00_master
SET     masscd = 'CL' ,
        maekdt = '1130923'
WHERE   maporf = 'ST00254/001'

UPDATE  AW_STG.GENIUS.zumedf00_masterendorsement
SET     messcd = 'CL' ,
        meekdt = '1130923'
WHERE   meporf = 'ST00254/001'

-- U001977795/001 
UPDATE  AW_STG.GENIUS.zumadf00_master
SET     maekdt = '1090916'
WHERE   maporf = 'U001977795/001'

UPDATE  AW_STG.GENIUS.zumedf00_masterendorsement
SET     meekdt = '1090916'
WHERE   meporf = 'U001977795/001'

-- U007183868/001
UPDATE  AW_STG.GENIUS.zumadf00_master
SET     masscd = 'CL' ,
        maekdt = '1130711'
WHERE   maporf = 'U007183868/001'

UPDATE  AW_STG.GENIUS.zumedf00_masterendorsement
SET     messcd = 'CL' ,
        meekdt = '1130711'
WHERE   meporf = 'U007183868/001'

-- U007184545/001 
UPDATE  AW_STG.GENIUS.zumadf00_master
SET     masscd = 'CL' ,
        maekdt = '1130515'
WHERE   maporf = 'U007184545/001'

UPDATE  AW_STG.GENIUS.zumedf00_masterendorsement
SET     messcd = 'CL' ,
        meekdt = '1130515'
WHERE   meporf = 'U007184545/001'

-- update FET to be DEDUCTION
UPDATE  AW_STG.GENIUS.ICRUREP_INCASRevenueCode
SET     iadosq = '2'
WHERE   iaamcd = 'FET'

-- 04-Nov-2009
-- switch CLM revenue code to be LAE for DEF amounts
-- update claims
UPDATE  AW_STG.GENIUS.ZKG3DF00_ClaimTransAmount
SET     G3AMCD = 'LAE'
FROM    AW_STG.GENIUS.ZKG0DF00_ClaimTransHeader ZKG0
        INNER JOIN AW_STG.GENIUS.ZKG3DF00_ClaimTransAmount zkg3 ON zkg0.g0fano = g3fano
                                                              AND g0fbcd = g3fbcd
                                                              AND g0f3cd = g3f3cd
        INNER JOIN AW_STG.GENIUS.zumadf00_master zuma ON g0manu = mamanu
                                                         AND g0mase = mamase
        INNER JOIN AW_STG.GENIUS.zkfadf00_claimmaster zkfa ON g0fano = fafano
WHERE   g3g3m2 = 'DEF'
        AND G3AMCD = 'CLM'
--and mamabn not in ( 'Bermuda' , 'london' , 'dublin' )
        AND macncd IN ( 'AWAU', 'NUIC', 'AWRE' )
        AND g0g0ri = ''
        AND g0ctha <> '2'
        AND g0f3rp >= '10901'

-- update zse3
UPDATE  AW_STG.GENIUS.ZSE3DF00_StatisticsAmount
SET     e3amcd = 'LAE'
FROM    AW_STG.GENIUS.ZSE3DF00_StatisticsAmount zse3
        INNER JOIN edw_staging.dbo.tmp_zse3_clm_fixes fix ON zse3.e3e0cd = fix.g0e0cd
                                                             AND zse3.e3e2cd = fix.G0E2CD
                                                             AND e3amcd = 'CLM'


-- tom quinn 10-Nov-2009
-- issue with TIRS Claim transaction FX rate
-- need to chg txn level rate to match reg date
UPDATE  SRC_TIRS_DB.dbo.EDW_CLM_Master
SET     curnt_xch_us_rt = 1.6493
FROM    SRC_TIRS_DB.dbo.EDW_CLM_Master
WHERE   clm_key IN ( '12156', '12157' )
        AND reg_dt = '08/01/2009'
        AND curnt_xch_us_rt <> 1


UPDATE  AW_STG.GENIUS.ZUENDF00_SectionDetEndorsement
SET     ENC2CD = 'GEN'
WHERE   enc2cd IN ( 'p1', 'p2' )


-- tom quinn
-- 30-dec-2009
-- fix assured record for ARTH0003
UPDATE  AW_STG.GENIUS.ZNN8DF00_AdditionalDetails
SET     N8AT05 = '524210' ,
        N8AT07 = '2824000000.00' ,
        N8AT08 = '1534000000.00' ,
        N8AD72 = '1534000000.00'
WHERE   N8NACD = 'ARTH0003'
        AND N8AV02 = 'EDT'



END 