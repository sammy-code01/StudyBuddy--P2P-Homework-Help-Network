# StudyBuddy - Peer-to-Peer Homework Help Network

An open peer-to-peer homework help platform with blockchain-based trust scoring that connects students who need help with those who can provide assistance.

## Features

- Decentralized help request system
- Multiple peer responses per request
- Response acceptance mechanism
- Blockchain-based trust score calculation
- Comprehensive rating system with comments
- User activity tracking (requests and responses)
- Request status management

## Smart Contract Functions

### Public Functions

- `create-request` - Create a new help request with subject, topic, and description
- `submit-response` - Submit a help response to an open request
- `accept-response` - Accept a helpful response and mark request as completed
- `rate-helper` - Rate a helper's assistance after request completion (1-5 stars)
- `close-request` - Close a request without accepting any response

### Read-Only Functions

- `get-request` - Retrieve help request details
- `get-response` - Retrieve response details
- `get-request-responses` - Get all responses for a specific request
- `get-user-requests` - Get all requests created by a user
- `get-user-responses` - Get all responses submitted by a user
- `get-trust-score` - Get user's trust score and rating statistics
- `get-rating` - Retrieve rating details with comment
- `has-rated` - Check if user has rated a specific request
- `get-request-count` - Get total number of help requests
- `get-response-count` - Get total number of responses
- `get-rating-count` - Get total number of ratings

## How Trust Scores Work

Trust scores range from 0 to 100, starting at 50 for new users:
- Ratings of 4-5 stars count as positive
- Ratings of 1-2 stars count as negative
- Rating of 3 stars is neutral
- Trust score adjusts based on the ratio of positive to negative ratings

## Usage Flow

1. Student creates a help request describing their homework problem
2. Other students submit responses with their explanations
3. Original requester reviews responses and accepts the most helpful one
4. Requester rates the helper, updating their trust score
5. Trust scores help identify reliable, helpful students in the network

## Technology Stack

- Stacks Blockchain
- Clarity Smart Contracts