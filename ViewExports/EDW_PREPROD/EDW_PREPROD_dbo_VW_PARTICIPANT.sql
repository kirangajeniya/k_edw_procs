

CREATE VIEW [dbo].[VW_PARTICIPANT]
AS
WITH MAP_PARTICIPANT_GROUPS_VIEW AS (SELECT
	CONVERT(VARCHAR(255), [Code]) COLLATE DATABASE_DEFAULT [PART_CD],
	CONVERT(VARCHAR(255), [Name]) COLLATE DATABASE_DEFAULT [BE_NAME],
	CONVERT(VARCHAR(255), [Legal Name_Name]) COLLATE DATABASE_DEFAULT [PART_LEGAL_NM],
	CONVERT(VARCHAR(255), ISNULL([AM Best_Code], 'Uncoded')) COLLATE DATABASE_DEFAULT [PART_AM_BEST],
	CONVERT(VARCHAR(250), [Participant Group_Name]) COLLATE DATABASE_DEFAULT [PART_GROUP],
	CONVERT(VARCHAR(250), [Security Group_Name]) COLLATE DATABASE_DEFAULT [SECURITY_GROUP],
	CONVERT(VARCHAR(50), ISNULL([AM Best_Code], 'Uncoded')) COLLATE DATABASE_DEFAULT [FINANCIAL_RATING_AMBEST],
	CONVERT(VARCHAR(50), ISNULL([Standard Poor_Code], 'Uncoded')) COLLATE DATABASE_DEFAULT [FINANCIAL_RATING_SP],
	CONVERT(VARCHAR(75), [Conformed Name_Name]) COLLATE DATABASE_DEFAULT [CONFORMED_NAME],
	CONVERT(VARCHAR(50),ISNULL([FFHID], 'Uncoded')) COLLATE DATABASE_DEFAULT [FFHID],
	CONVERT(VARCHAR(50),ISNULL([AM Best ICR_Code], 'Uncoded')) COLLATE DATABASE_DEFAULT [AM_Best_ICR_Code]
FROM [MDS].[mdm].[Participant]
WHERE NOT [Participant Group_Name] IS NULL)

SELECT  Participant.part_cd COLLATE SQL_Latin1_General_CP1_CI_AS [PART_CD2] ,
        Participant.BE_ID ,
        Participant.START_DATE ,
        Participant.END_DATE ,
        Participant.PART ,
        Participant.PART_NAME ,
        Participant.PART_CD ,
        Participant.PART_CTRY ,
        Participant.PART_MKT_CAP ,
        Participant.PART_ADDR_NM ,
        Participant.PART_NAIC ,
        Participant.PARTT_FAX_NBR ,
        Participant.PART_ST ,
        Participant.PART_ADDR ,
        Participant.PART_D_AND_B ,
        Participant.PART_REG ,
        Participant.PART_ANN_REV ,
        Participant.PART_FORTUNE_500 ,
        Participant.PART_POSTAL_CD ,
        Participant.PART_LEGAL_NM ,
        Participant.PART_PHONE_NER ,
        Participant.PART_TICKER ,
        participant_group.CONFORMED_NAME , 
        participant_group.PART_AM_BEST ,
        participant_group.PART_GROUP ,
        participant_group.SECURITY_GROUP ,
        participant_group.FINANCIAL_RATING_AMBEST ,
        participant_group.FINANCIAL_RATING_SP ,
		participant_group.FFHID,
		participant_group.AM_Best_ICR_Code,
        MIN(participant.BE_ID) OVER ( PARTITION BY participant.PART_CD ) AS MaxBe_Id
FROM    [EDW_PREPROD].DBO.MAP_PARTICIPANT_EDW Participant
        LEFT OUTER JOIN MAP_PARTICIPANT_GROUPS_VIEW PARTICIPANT_GROUP
          ON PARTICIPANT_GROUP.part_cd  = PARTICIPANT.part_cd
UNION ALL
SELECT  'Others' ,
        'Others' ,
        '1753-01-01 00:00:00.000' ,
        '9999-12-31 00:00:00.000' ,
         'Others' ,
        'Sundry Reinsurers' ,
        'Others' ,
         'Others' ,
        'Uncoded' ,
         'Uncoded' ,
         'Uncoded' ,
        'Uncoded' ,        
 'Uncoded' , 'Uncoded' , 'Uncoded' , 'Uncoded' ,   'Uncoded' , 'Uncoded' ,       'Uncoded' ,
        'Uncoded' ,
         'Uncoded' ,         'Uncoded' ,
        'Sundry Reinsurers' ,
       '-9999',
        'Sundry Reinsurers',
         'Sundry Reinsurers' ,
        '-9999',
        '-9999' ,
		'Uncoded' ,'Uncoded',
        'Others'
            
            
            
            

