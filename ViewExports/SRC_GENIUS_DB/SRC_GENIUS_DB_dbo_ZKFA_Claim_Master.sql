



CREATE  VIEW dbo.ZKFA_Claim_Master
AS
SELECT     FAFANO AS [Claim Master Code], FAFANU AS [ClM Master Number], FAFASE AS [ClM Master Sequence], FAFAFN AS [ClM Claim Number], 
                      FAFAMS AS [ClM Cm Mstr Status Code], FAFANG AS [ClM Narrative Group Code], FAFAMR AS [Claim Master Ref], FAFANR AS [Claim Notific Ref], 
                      FAFATL AS [Claim Title], FAFADL AS [ClM Date of Loss From], FAFADT AS [Date of Loss To], FAFADQ AS [Date of Loss Qual], FAFATM AS [Time of Loss], 
                      FAFADE AS [Date of Event], FAFADA AS [ClM Advised Date], FAFAAQ AS [Advice Type Qual], FAFANC AS [ClM Adviser Name Code], 
                      FAFAAR AS [Adviser Reference], FAFAYA AS [ClM Year of Account], FAFAAD AS [Attachment Date], FAFAHI AS [Handled Internally], 
                      FAFASC AS [ClM asC Currency], FAFACC AS [ClM Claimant Name Code], FAFAIN AS [ClM assured Name Code], 
                      FAFALB AS [ClM Loss Broker Name Code], FAFAB1 AS [Loss Broker Ref 1], FAFAB2 AS [Loss Broker Ref 2], FAFAAC AS [ClM Loss Area Code], 
                      FAFA1L AS [ClM Loss Analysis 1 Code], FAFA2L AS [ClM Loss Analysis 2 Code], FAFA3L AS [ClM Loss Analysis 3 Code], 
                      FAFA4L AS [ClM Loss Analysis 4 Code], FAFA1Q AS [ClM Lvl 1 Cat Qualifier], FAFA1C AS [ClM Lvl 1 Cat Code], FAFA2Q AS [ClM Lvl 2 Cat Qualifier], 
                      FAFA2C AS [ClM Lvl 2 Cat Code], FAFA3Q AS [ClM Lvl 3 Cat Qualifier], FAFA3C AS [ClM Lvl 3 Cat Code], FAFAL1 AS [ClM Loss Fg 1 Val List Cd], 
                      FAFAV1 AS [ClM Loss Fg 1 Value Code], FAFAL2 AS [ClM Loss Fg 2 Val List Cd], FAFAV2 AS [ClM Loss Fg 2 Value Code], 
                      FAFAL3 AS [ClM Loss Fg 3 Val List Cd], FAFAV3 AS [ClM Loss Fg 3 Value Code], FAFAL4 AS [ClM Loss Fg 4 Val List Cd], 
                      FAFAV4 AS [ClM Loss Fg 4 Value Code], FAFAL5 AS [ClM Loss Fg 5 Val List Cd], FAFAV5 AS [ClM Loss Fg 5 Value Code], 
                      FAFAL6 AS [ClM Loss Fg 6 Val List Cd], FAFAV6 AS [ClM Loss Fg 6 Value Code], FAFAHB AS [ClM Hndl Bch Name Code], 
                      FAFADC AS [ClM Handling Dep Code], FAFAHC AS [ClM Handling Name Code], FAFALM AS [Date of Last Mvmt], FAFALS AS [Date Last Seen], 
                      FAFARN AS [Next Review Date], FAK701 AS [Cl Product Code], FAK70A AS [Cl Product Sequence], FAFAJC AS [ClM U/A Mstr Maj Typ Code], 
                      FAFAMC AS [ClM U/A Mstr Min Typ Code], FAFAC1 AS [ClM U/A Class 1 Code], FAFAT1 AS [ClM U/A Trade 1 Code], FAFA1A AS [ClM U/A 1st Area Code], 
                      FAFA2A AS [ClM U/A 2nd Area Code], FAFA3A AS [ClM U/A 3rd Area Code], FAFADU AS [ClM Date Last Updated], FAFAUU AS [ClM User Last Updated], 
                      FAFAST AS [ClM Security Type One], FAFASF AS [ClM Security Field One], FAFASY AS [ClM Security Type Two], 
                      FAFASG AS [ClM Security Field Two]
FROM         AWAC_Staging.dbo.ZKFADF00_ClaimMaster_WHS





