resource "aws_iam_role" "github_actions" {

  name = "ecommerce-store-github-actions"

  assume_role_policy = jsonencode({

    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Federated = aws_iam_openid_connect_provider.github.arn
      }
      Action = "sts:AssumeRoleWithWebIdentity"
      Condition = {
        StringEquals = {
          "token.actions.githubusercontent.com:aud" = "sts.amazonaws.com"
        }

        StringLike = {
          "token.actions.githubusercontent.com:sub" = [
            "repo:taiwo17/E-CommerceStore:ref:refs/heads/feature/*",
            "repo:taiwo17/E-CommerceStore:ref:refs/heads/main"
          ]
        }
      }
    }]
  })

  tags = {
    Name        = "ecommerce-store-github-actions"
    Project     = "ecommerce-store"
    Environment = "dev"
    ManagedBy   = "Terraform"
  }

}

resource "aws_iam_role_policy" "github_actions_ecr" {
  name = "ecommerce-store-github-actions-ecr-push"
  role = aws_iam_role.github_actions.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "ECRAuthorization"
        Effect   = "Allow"
        Action   = ["ecr:GetAuthorizationToken"]
        Resource = "*"
      },
      {
        Sid    = "ECRImagePush"
        Effect = "Allow"
        Action = [
          "ecr:BatchCheckLayerAvailability",
          "ecr:CompleteLayerUpload",
          "ecr:InitiateLayerUpload",
          "ecr:PutImage",
          "ecr:UploadLayerPart"
        ]
        Resource = var.ecr_repository_arns
      }
    ]
  })
}
