
/*****************************************************************************
      **
      **          Date:       Author:       Description:
      **          ----------  ------------  ---------------------------------------
      **          10/21/15    Mohamamd Mahmood	Convert columns to Varchar 4000 from Varchar Max.
     
      ******************************************************************************/
CREATE VIEW [dbo].[VW_PARTICIPANT_COGNOS]
AS 
SELECT  Participant.part_cd COLLATE Latin1_General_CI_AI [PART_CD2] ,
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
        MIN(participant.BE_ID) OVER ( PARTITION BY participant.PART_CD ) AS MaxBe_Id
FROM    [EDW_PREPROD].DBO.MAP_PARTICIPANT_EDW Participant
        LEFT OUTER JOIN [EDW_STAGING].[dbo].[MAP_PARTICIPANT_GROUPS] PARTICIPANT_GROUP
          ON PARTICIPANT_GROUP.part_cd COLLATE SQL_Latin1_General_CP1_CI_AS = PARTICIPANT.part_cd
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
        'Others'
