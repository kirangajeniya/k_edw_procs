
CREATE  VIEW premium_singapore.clm_section 
AS 
SELECT claim , clmant , loss  , loss2 , clitem , itemno , ROW_NUMBER() OVER (PARTITION BY claim ORDER BY claim) 
AS "Row_number" FROM premium_singapore.clm120


