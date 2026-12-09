# Immich-IaC

An IaC deployed and managed Immich implementation backed by Tailscale

## Description

An easy-to-deploy Immich setup that leverages Infrastructure as Code to automatically provision and secure the application and supporting services.

I chose this project because there are interesting access considerations where share links need to be publicly accessible, but the administration and supporting services like Redis and postgres need to remain private. Also, I might be reading too much into the reproducibility aspect, but this project is also intended to get a setup that can be readily packaged up and deployed. Whether or not the decision had anything to do with the fact that this is very convenient excuse to actually get off my butt and get a fully functional Immich implementation going cannot be proven in court and I have been advised by my legal counsel not to answer any questions on the matter.

## Getting Started

### Dependencies

* 

### Setup

* 

### Deployment

* 

## Validation

*

## Thoughts

### What worked well



### What was difficult

Lots of ins and outs with Terraform. I have an existing setup that I've been maintaining and started trying to keep it all in there since I'm also using Portainer for it. That put me down a monorepo rabbit hole and as tempting as it is to get all the details of that right, I could see it eating up a lot of precious time.

### What I would do differently

After I get the assignment in, I plan on putting this together with my other stack in a monorepo to more efficiently manage some of the shared resources.

### AI disclosure

When I was googling the best practice for splitting up 

## License

This project is licensed under the NUNYA License - do not ask to see where the LICENSE.md file is for details
